import re

import markup
import tagging

WORD = re.compile(r"\S+|\s+")
MARKS = re.compile("[\u0591-\u05bd\u05bf\u05c1\u05c2\u05c4-\u05c7]")
NEUTRAL_WORDS = {"יהוה", "יי", "ה", "יקוק", "אדני", "אלהים", "יה"}
SENTENCE_END = re.compile(r"[.:׃;!?]\s*$")
SMALL = "small"
VARIANT = "variant"
YAALEH_FRAGMENT_KINDS = ("RC", "CHM", "PESACH", "SUKKOT")
YAALEH_CONTINUATION = re.compile(r"(^| )(ו?זכרנו) (יהוה|יי|ה)? ?אלהינו בו לטובה")
PARENTHETICAL = re.compile(r"\(([^()]{1,90})\)")


def word_class(token):
    letters = markup.HEBREW_LETTER.findall(token)
    if MARKS.search(token):
        return "p"
    if len(letters) < 2:
        return "n"
    bare = re.sub(r"[^א-ת]", "", token)
    if bare in NEUTRAL_WORDS:
        return "n"
    return "u"


def word_tokens(runs):
    tokens = []
    for value, styles in runs:
        if value == markup.BREAK:
            tokens.append([value, styles, "b"])
            continue
        for match in WORD.finditer(value):
            piece = match.group(0)
            kind = "s" if piece.isspace() else word_class(piece)
            tokens.append([piece, styles, kind])
    return tokens


def unpointed_share(runs):
    counts = {"p": 0, "u": 0}
    for _, _, kind in word_tokens(runs):
        if kind in counts:
            counts[kind] += 1
    total = counts["p"] + counts["u"]
    if total == 0:
        return None
    return counts["u"] / total


def resolve_neutral(tokens, decided):
    initial = list(decided)
    for index in range(len(tokens)):
        if initial[index] is not None:
            continue
        before = next((initial[j] for j in range(index - 1, -1, -1) if initial[j] is not None), None)
        after = next((initial[j] for j in range(index + 1, len(tokens)) if initial[j] is not None), None)
        if before is None and after is None:
            decided[index] = SMALL in tokens[index][1]
        elif before is None:
            decided[index] = after
        elif after is None:
            decided[index] = before
        else:
            decided[index] = before and after
    return decided


def resmall(runs):
    tokens = word_tokens(runs)
    decided = []
    for value, styles, kind in tokens:
        if VARIANT in styles:
            decided.append(False)
        elif SMALL not in styles or kind == "b":
            decided.append(None if kind in "ns" and SMALL in styles else (SMALL in styles))
        elif kind == "p":
            decided.append(False)
        elif kind == "u":
            decided.append(True)
        else:
            decided.append(None)
    resolve_neutral(tokens, decided)
    rebuilt = []
    for (value, styles, kind), small in zip(tokens, decided):
        if kind == "b":
            rebuilt.append((value, frozenset()))
            continue
        new_styles = set(styles)
        if small:
            new_styles.add(SMALL)
        else:
            new_styles.discard(SMALL)
        rebuilt.append((value, frozenset(new_styles)))
    return markup.normalize_runs(rebuilt)


def leading_label(runs, max_words=7):
    tokens = word_tokens(runs)
    words = 0
    cut = None
    position = 0
    for value, styles, kind in tokens:
        if kind == "b":
            return runs
        if kind == "s":
            position += len(value)
            continue
        if SMALL in styles:
            position += len(value)
            continue
        if kind == "p":
            break
        if kind == "u" or kind == "n":
            words += 1
            position += len(value)
            if value.endswith(":") or value.endswith(".") or value.endswith(")") or value in ("-", "–", "—"):
                cut = position
            if words >= max_words:
                break
    if cut is None:
        return runs
    rest = markup.flat_text(runs)[cut:]
    if not markup.is_pointed(rest):
        return runs
    head, tail = markup.split_runs_at(runs, cut)
    return markup.normalize_runs(markup.add_style(head, SMALL) + [(" ", frozenset())] + tail)


def visible_body(runs):
    return [(v, s) for v, s in runs if v != markup.BREAK and SMALL not in s and v.strip()]


def leading_small_text(runs):
    text = []
    for value, styles in runs:
        if value == markup.BREAK:
            if text:
                break
            continue
        if SMALL in styles:
            text.append(value)
        elif value.strip():
            break
        else:
            text.append(value)
    return "".join(text).strip()


def small_regions(runs):
    regions = []
    position = 0
    start = None
    for value, styles in runs:
        length = len(value)
        is_small = value != markup.BREAK and SMALL in styles
        if is_small and start is None:
            start = position
        if not is_small and start is not None:
            if value == markup.BREAK or value.strip():
                regions.append((start, position))
                start = None
        position += length
    if start is not None:
        regions.append((start, position))
    return regions


def split_inline_insertions(runs, tefilla, notes):
    text = markup.flat_text(runs)
    is_yaaleh = tagging.has_yaaleh(markup.normalize_for_match(text))
    pieces = []
    cursor = 0
    for start, end in small_regions(runs):
        if start == 0:
            continue
        region_text = text[start:end]
        kind = tagging.label_kind(region_text)
        if kind is None:
            continue
        region_runs = markup.split_runs_at(markup.split_runs_at(runs, end)[0], start)[1]
        before = text[cursor:start]
        if unpointed_share(region_runs) == 1.0:
            fragment = is_yaaleh and kind in YAALEH_FRAGMENT_KINDS
            if (SENTENCE_END.search(before) or fragment) and markup.is_pointed(text[end:]):
                pieces.append((cursor, start, None))
                cursor = start
            continue
        after = text[end:]
        bounded_before = bool(SENTENCE_END.search(before)) or not before.strip()
        bounded_after = bool(SENTENCE_END.search(region_text)) or not after.strip()
        if bounded_before and bounded_after:
            pieces.append((cursor, start, None))
            pieces.append((start, end, kind))
            cursor = end
        else:
            pieces.append((cursor, start, None))
            pieces.append((start, end, "SUBSTITUTION"))
            cursor = end
            notes.append(("substitution", markup.normalize(region_text)[:80]))
    if not pieces:
        return [(runs, None)]
    pieces.append((cursor, len(text), None))
    result = []
    for start, end, kind in pieces:
        if end <= start:
            continue
        head = markup.split_runs_at(runs, end)[0]
        piece = markup.split_runs_at(head, start)[1]
        if not markup.visible_runs(piece):
            continue
        if kind == "SUBSTITUTION":
            piece = markup.add_style(markup.strip_style(piece, SMALL), VARIANT)
            if result and result[-1][1] in (None, "SUBSTITUTION_HOST"):
                previous_runs = result[-1][0]
                result[-1] = (markup.normalize_runs(previous_runs + [(" ", frozenset())] + piece), "SUBSTITUTION_HOST")
                continue
            result.append((piece, "SUBSTITUTION_HOST"))
            continue
        if result and result[-1][1] == "SUBSTITUTION_HOST" and kind is None:
            result[-1] = (markup.normalize_runs(result[-1][0] + [(" ", frozenset())] + piece), None)
            continue
        result.append((piece, kind))
    return [(piece, None if kind == "SUBSTITUTION_HOST" else kind) for piece, kind in result]


def split_on_break_after_instruction(runs):
    text = markup.flat_text(runs)
    index = text.find(markup.BREAK)
    if index <= 0:
        return [runs]
    head, tail = markup.split_runs_at(runs, index)
    if not markup.visible_runs(tail):
        return [runs]
    head_share = unpointed_share(head)
    tail_share = unpointed_share(tail)
    if head_share is not None and head_share >= 0.5 and tail_share is not None and tail_share < 0.5:
        return [head] + split_on_break_after_instruction(tail)
    return [runs]


def classify(runs, leaf_pointed):
    share = unpointed_share(runs)
    if markup.is_entirely(runs, SMALL):
        if labelled_variant(runs):
            return "prayer", leading_label(resmall(runs))
        if share is None or share >= 0.5:
            return "instruction", markup.strip_style(runs, SMALL)
        return "prayer", unwrap_labelled_variants(leading_label(resmall(runs)))
    if share is not None and share >= 0.85 and not looks_like_prayer(runs):
        return "instruction", runs
    adjusted = resmall(runs) if any(SMALL in s for _, s in runs) else runs
    adjusted = leading_label(adjusted)
    adjusted = unwrap_labelled_variants(adjusted)
    adjusted = pointed_leading_label(adjusted)
    if not visible_body(adjusted):
        return "instruction", markup.strip_style(adjusted, SMALL)
    return "prayer", adjusted


def labelled_variant(runs):
    text = markup.flat_text(runs)
    colon = text.find(":")
    if colon <= 0 or colon > 40 or markup.BREAK in text:
        return False
    if tagging.label_kind(text[:colon]) is None:
        return False
    rest = text[colon + 1:]
    return markup.is_pointed(rest) and len(rest.split()) <= 6


def unwrap_labelled_variants(runs):
    text = markup.flat_text(runs)
    spans = []
    for match in PARENTHETICAL.finditer(text):
        if match.start() == 0 or not text[: match.start()].strip():
            continue
        if tagging.label_kind(match.group(1)) is None:
            continue
        spans.append((match.start(), match.end()))
    if not spans:
        return runs
    result = []
    cursor = 0
    for start, end in spans:
        head = markup.split_runs_at(runs, start)[0]
        result.extend(markup.split_runs_at(head, cursor)[1])
        middle = markup.split_runs_at(markup.split_runs_at(runs, end)[0], start)[1]
        result.extend(markup.add_style(markup.strip_style(middle, SMALL), VARIANT))
        cursor = end
    result.extend(markup.split_runs_at(runs, cursor)[1])
    return markup.normalize_runs(result)


def looks_like_prayer(runs):
    text = markup.normalize_for_match(markup.flat_text(runs))
    return bool(re.search(r"(^| )ברוך (אתה|שם)|(^| )(יי|יהוה|ה)( |$)", text))


def is_heading(runs, leaf_length):
    visible = markup.visible_runs(runs)
    if not visible:
        return False
    text = markup.flat_text(runs).strip()
    if markup.BREAK in text:
        return False
    words = text.split()
    if all("big" in s for _, s in visible):
        return True
    if leaf_length >= 30 and all("b" in s for _, s in visible) and len(words) <= 6 and not markup.is_pointed(text) and markup.HEBREW_LETTER.search(text):
        return True
    return False


def split_yaaleh_continuation(runs):
    from overrides import skeleton_with_map
    raw = markup.flat_text(runs)
    text, mapping = skeleton_with_map(raw)
    match = YAALEH_CONTINUATION.search(text)
    if match is None or match.start(2) == 0:
        return [runs]
    cut = mapping[match.start(2)]
    head, tail = markup.split_runs_at(runs, cut)
    if not markup.visible_runs(head) or not markup.visible_runs(tail):
        return [runs]
    return [head, tail]


def pointed_leading_label(runs):
    if leading_small_text(runs):
        return runs
    text = markup.flat_text(runs)
    colon = text.find(":")
    if colon <= 0 or colon > 30:
        return unpointed_leading_label(runs, text)
    prefix = text[: colon + 1]
    if markup.BREAK in prefix or len(prefix.split()) > 3:
        return runs
    if tagging.label_kind(prefix) is None:
        return runs
    head, tail = markup.split_runs_at(runs, colon + 1)
    return markup.normalize_runs(markup.add_style(head, SMALL) + tail)


def split_labelled_lines(runs):
    text = markup.flat_text(runs)
    if markup.BREAK not in text:
        return [runs]
    lines = []
    start = 0
    for index, char in enumerate(text + markup.BREAK):
        if char == markup.BREAK:
            head = markup.split_runs_at(runs, index)[0]
            lines.append(markup.split_runs_at(head, start)[1])
            start = index + 1
    labelled = [bool(leading_small_text(line)) and tagging.label_kind(leading_small_text(line)) is not None for line in lines]
    if sum(labelled) < 1:
        return [runs]
    return [markup.normalize_runs(line) for line in lines if markup.visible_runs(line)]


def unpointed_leading_label(runs, text):
    cut = 0
    words = 0
    for match in WORD.finditer(text):
        piece = match.group(0)
        if piece.isspace():
            continue
        kind = word_class(piece)
        if kind == "p":
            break
        if kind != "u" or words >= 3:
            return runs
        words += 1
        cut = match.end()
    if words == 0 or not markup.is_pointed(text[cut:]):
        return runs
    if tagging.label_kind(text[:cut]) is None:
        return runs
    head, tail = markup.split_runs_at(runs, cut)
    return markup.normalize_runs(markup.add_style(head, SMALL) + tail)
