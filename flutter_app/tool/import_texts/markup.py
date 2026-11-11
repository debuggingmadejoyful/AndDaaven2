import html
import re

STYLE_ORDER = ("small", "b", "i")
TAG_ALIASES = {"b": "b", "strong": "b", "i": "i", "em": "i", "small": "small", "big": "big"}
TOKEN = re.compile(r"<\s*(/?)\s*([a-zA-Z][a-zA-Z0-9]*)[^>]*?(/?)\s*>|([^<]+)|(<)")
NIKUD = re.compile("[ְ-ׇּׁׂ]")
HEBREW_LETTER = re.compile("[א-ת]")
LATIN_LETTER = re.compile("[A-Za-z]")
MATCH_MARKS = re.compile("[֑-ׇ׳״'\"″׳’‘“”]")
WHITESPACE = re.compile(r"\s+")
BREAK = "\n"


def runs_of(text):
    runs = []
    stack = []
    for match in TOKEN.finditer(text or ""):
        closing, name, self_closing, chunk, stray = match.groups()
        if chunk is not None or stray is not None:
            value = html.unescape(chunk if chunk is not None else stray)
            if value:
                runs.append((value, frozenset(stack)))
            continue
        name = name.lower()
        if name == "br":
            runs.append((BREAK, frozenset()))
            continue
        style = TAG_ALIASES.get(name)
        if style is None or self_closing:
            continue
        if closing:
            for index in range(len(stack) - 1, -1, -1):
                if stack[index] == style:
                    del stack[index]
                    break
        else:
            stack.append(style)
    return normalize_runs(runs)


def normalize_runs(runs, trim=True):
    cleaned = []
    for value, styles in runs:
        if value == BREAK:
            cleaned.append((BREAK, frozenset()))
            continue
        value = value.replace(" ", " ").replace("\r", " ").replace("\t", " ").replace("\n", " ")
        value = re.sub(r" {2,}", " ", value)
        if value:
            cleaned.append((value, frozenset(styles)))
    merged = []
    for value, styles in cleaned:
        if merged and value != BREAK and merged[-1][0] != BREAK and merged[-1][1] == styles:
            merged[-1] = (merged[-1][0] + value, styles)
        else:
            merged.append((value, styles))
    for index, (value, styles) in enumerate(merged):
        if value != BREAK and not value.strip() and styles:
            before = merged[index - 1][1] if index > 0 and merged[index - 1][0] != BREAK else frozenset()
            after = merged[index + 1][1] if index + 1 < len(merged) and merged[index + 1][0] != BREAK else frozenset()
            merged[index] = (value, styles & before & after)
    result = []
    for value, styles in merged:
        if result and value != BREAK and result[-1][0] != BREAK and result[-1][1] == styles:
            result[-1] = (result[-1][0] + value, styles)
        else:
            result.append((value, styles))
    return trim_runs(result) if trim else [run for run in result if run[0]]


def trim_runs(runs):
    runs = list(runs)
    while runs and (runs[0][0] == BREAK or not runs[0][0].strip()):
        runs.pop(0)
    while runs and (runs[-1][0] == BREAK or not runs[-1][0].strip()):
        runs.pop()
    if runs:
        runs[0] = (runs[0][0].lstrip(), runs[0][1])
        runs[-1] = (runs[-1][0].rstrip(), runs[-1][1])
    collapsed = []
    for run in runs:
        if run[0] == BREAK and collapsed and collapsed[-1][0] == BREAK:
            continue
        collapsed.append(run)
    return [run for run in collapsed if run[0]]


def serialize(runs):
    runs = trim_runs(runs)
    output = []
    open_stack = []
    for value, styles in runs:
        if value == BREAK:
            while open_stack:
                output.append("</" + open_stack.pop() + ">")
            output.append("<br>")
            continue
        wanted = [style for style in STYLE_ORDER if style in styles]
        common = 0
        while common < len(open_stack) and common < len(wanted) and open_stack[common] == wanted[common]:
            common += 1
        while len(open_stack) > common:
            output.append("</" + open_stack.pop() + ">")
        for style in wanted[common:]:
            output.append("<" + style + ">")
            open_stack.append(style)
        output.append(value)
    while open_stack:
        output.append("</" + open_stack.pop() + ">")
    text = "".join(output)
    text = re.sub(r"\s*<br>\s*", "<br>", text)
    text = re.sub(r" {2,}", " ", text)
    return text.strip()


def clean(text):
    return serialize(runs_of(text))


def plain(text):
    return WHITESPACE.sub(" ", "".join(" " if v == BREAK else v for v, _ in runs_of(text))).strip()


def visible_runs(runs):
    return [(v, s) for v, s in runs if v != BREAK and v.strip()]


def is_entirely(runs, style):
    visible = visible_runs(runs)
    return bool(visible) and all(style in s for _, s in visible)


def strip_style(runs, style):
    return normalize_runs([(v, s - {style}) for v, s in runs], trim=False)


def add_style(runs, style):
    return normalize_runs([(v, s | {style}) if v != BREAK else (v, s) for v, s in runs], trim=False)


def pointed_ratio(text):
    letters = len(HEBREW_LETTER.findall(text))
    if letters == 0:
        return None
    return len(NIKUD.findall(text)) / letters


def is_pointed(text):
    ratio = pointed_ratio(text)
    return ratio is not None and ratio >= 0.3


def is_unpointed(text):
    ratio = pointed_ratio(text)
    return ratio is not None and ratio < 0.12


def has_latin(text):
    return bool(LATIN_LETTER.search(text))


def normalize(text):
    value = plain(text) if "<" in (text or "") else (text or "")
    value = value.replace("־", " ").replace("‑", "").replace("‐", "")
    value = MATCH_MARKS.sub("", value)
    value = value.replace("׀", " ").replace("׃", " ")
    return WHITESPACE.sub(" ", value).strip()


def normalize_for_match(text):
    value = normalize(text)
    value = re.sub(r"\([^)]{0,40}\)", " ", value)
    value = re.sub(r"[\[\]{}.,:;!?|\-–—*]", " ", value)
    return WHITESPACE.sub(" ", value).strip()


def split_runs_at(runs, cut):
    left, right = [], []
    position = 0
    for value, styles in runs:
        length = len(value) if value != BREAK else 1
        if position + length <= cut:
            left.append((value, styles))
        elif position >= cut:
            right.append((value, styles))
        else:
            offset = cut - position
            left.append((value[:offset], styles))
            right.append((value[offset:], styles))
        position += length
    return normalize_runs(left, trim=False), normalize_runs(right, trim=False)


def flat_text(runs):
    return "".join(v for v, _ in runs)
