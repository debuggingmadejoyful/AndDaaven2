import json
import re

import markup
import tagging

SKELETON_DROP = re.compile("[֑-ׇ׳״'\"`’‘“”‑‐]")
SKELETON_SPACE = re.compile(r"[^א-תA-Za-z0-9]+")


def skeleton(text):
    value = SKELETON_DROP.sub("", text.replace("־", " "))
    return SKELETON_SPACE.sub(" ", value).strip().lower()


def skeleton_with_map(raw):
    chars = []
    mapping = []
    pending_space = False
    for index, char in enumerate(raw):
        if SKELETON_DROP.match(char):
            continue
        if re.match("[א-תA-Za-z0-9]", char):
            if pending_space and chars:
                chars.append(" ")
                mapping.append(index)
            pending_space = False
            chars.append(char.lower())
            mapping.append(index)
        else:
            pending_space = True
    return "".join(chars), mapping


def locate(raw, marker):
    text, mapping = skeleton_with_map(raw)
    target = skeleton(marker)
    position = text.find(target)
    if position < 0:
        return None
    return mapping[position]


def matches_value(rule_value, value):
    if rule_value in (None, "*"):
        return True
    if isinstance(rule_value, list):
        return value in rule_value
    return rule_value == value


class Rules:
    def __init__(self, data):
        self.data = data
        self.used = set()
        for name in ("paragraphs", "sections", "splits", "newSections"):
            for rule in data.get(name, []):
                condition = rule.get("condition")
                if condition is not None and condition not in tagging.CONDITIONS:
                    raise ValueError("unknown condition in override: %r" % rule)
                for piece_condition in rule.get("conditions", []) or []:
                    if piece_condition is not None and piece_condition not in tagging.CONDITIONS:
                        raise ValueError("unknown condition in override: %r" % rule)

    def mark(self, name, index):
        self.used.add((name, index))

    def unused(self):
        result = []
        for name in ("paragraphs", "sections", "splits", "newSections", "dropTranslation"):
            for index, rule in enumerate(self.data.get(name, [])):
                if (name, index) not in self.used:
                    result.append({"kind": name, **rule})
        return result

    def dropped_translation_indices(self, leaf_ref, length):
        dropped = set()
        for index, rule in enumerate(self.data.get("dropTranslation", [])):
            if rule["ref"] != leaf_ref:
                continue
            self.mark("dropTranslation", index)
            ranges = rule.get("segments")
            if not ranges:
                return True
            for start, end in ranges:
                dropped.update(range(start, min(end, length - 1) + 1))
        return dropped

    def scoped(self, name, nusach, tefilla):
        for index, rule in enumerate(self.data.get(name, [])):
            if matches_value(rule.get("nusach"), nusach) and matches_value(rule.get("tefilla"), tefilla):
                yield index, rule

    @staticmethod
    def section_matches(rule, section):
        wanted = rule.get("section")
        if wanted in (None, "*"):
            return True
        return skeleton(wanted) == skeleton(section["title"])

    @staticmethod
    def paragraph_text(item):
        return markup.flat_text(item["he_runs"])

    def find(self, rule, sections):
        prefix = skeleton(rule["prefix"]) if rule.get("prefix") else None
        exact = rule.get("exact", False)
        found = []
        for section in sections:
            if not self.section_matches(rule, section):
                continue
            for position, item in enumerate(section["paragraphs"]):
                text = skeleton(self.paragraph_text(item))
                if prefix is None or (text == prefix if exact else text.startswith(prefix)):
                    found.append((section, position))
        return found

    def apply_structure(self, nusach, tefilla, sections, report):
        for index, rule in self.scoped("splits", nusach, tefilla):
            for section, position in self.find(rule, sections):
                item = section["paragraphs"][position]
                pieces = split_item(item, rule)
                if pieces is None:
                    report.note("split marker not found", json.dumps(rule, ensure_ascii=False))
                    continue
                self.mark("splits", index)
                section["paragraphs"][position:position + 1] = pieces
        for index, rule in self.scoped("newSections", nusach, tefilla):
            hits = self.find(rule, sections)
            if not hits:
                continue
            self.mark("newSections", index)
            section, position = hits[0]
            moved = section["paragraphs"][position:]
            if rule.get("through"):
                through = skeleton(rule["through"])
                end = next(
                    (i for i, item in enumerate(moved) if skeleton(self.paragraph_text(item)).startswith(through)),
                    len(moved) - 1,
                )
                moved = moved[: end + 1]
            del section["paragraphs"][position:position + len(moved)]
            new_section = {
                "title": rule["title"],
                "titleEn": rule.get("titleEn"),
                "condition": None,
                "paragraphs": moved,
                "ref": section.get("ref"),
                "ancestors": section.get("ancestors", []),
            }
            insert_at = sections.index(section) + 1
            sections.insert(insert_at, new_section)
            remainder = section["paragraphs"][position:]
            if rule.get("through") and remainder:
                del section["paragraphs"][position:]
                sections.insert(
                    insert_at + 1,
                    {
                        "title": rule.get("remainderTitle", section["title"]),
                        "titleEn": rule.get("remainderTitleEn", section.get("titleEn")),
                        "condition": None,
                        "paragraphs": remainder,
                        "ref": section.get("ref"),
                        "ancestors": section.get("ancestors", []),
                    },
                )
        sections[:] = [section for section in sections if section["paragraphs"]]

    def apply_tags(self, nusach, tefilla, sections, report):
        for index, rule in self.scoped("sections", nusach, tefilla):
            for section in sections:
                if self.section_matches(rule, section):
                    self.mark("sections", index)
                    section["condition"] = rule.get("condition")
                    if "title" in rule:
                        section["title"] = rule["title"]
        for index, rule in self.scoped("paragraphs", nusach, tefilla):
            hits = self.find(rule, sections)
            if not hits:
                continue
            self.mark("paragraphs", index)
            for section, position in hits:
                targets = [position]
                if rule.get("through"):
                    through = skeleton(rule["through"])
                    end = position
                    for offset in range(position, len(section["paragraphs"])):
                        end = offset
                        if offset > position and skeleton(self.paragraph_text(section["paragraphs"][offset])).startswith(through):
                            break
                    targets = list(range(position, end + 1))
                for target in targets:
                    item = section["paragraphs"][target]
                    if "condition" in rule:
                        item["condition"] = rule["condition"]
                    if "instruction" in rule:
                        item["instruction"] = rule["instruction"]
                        if rule["instruction"]:
                            item["he_runs"] = markup.strip_style(item["he_runs"], "small")
                    if rule.get("smallPrefix"):
                        item["he_runs"] = small_prefix(item["he_runs"], rule["smallPrefix"])
                if not rule.get("all", True):
                    break


def small_prefix(runs, marker):
    raw = markup.flat_text(runs)
    end_marker = locate(raw, marker)
    if end_marker is None:
        return runs
    target = skeleton(marker)
    text, mapping = skeleton_with_map(raw)
    position = text.find(target)
    last = mapping[position + len(target) - 1] + 1
    while last < len(raw) and not raw[last].isspace() and not re.match("[א-ת]", raw[last]):
        last += 1
    head, tail = markup.split_runs_at(runs, last)
    return markup.normalize_runs(markup.add_style(head, "small") + tail)


def split_item(item, rule):
    raw = markup.flat_text(item["he_runs"])
    cuts = []
    for marker in rule["at"]:
        position = locate(raw, marker)
        if position is None or position == 0:
            return None
        cuts.append(position)
    cuts = sorted(set(cuts))
    pieces = []
    remaining = item["he_runs"]
    offset = 0
    for cut in cuts:
        head, remaining = markup.split_runs_at(remaining, cut - offset)
        offset = cut
        pieces.append(head)
    pieces.append(remaining)
    conditions = rule.get("conditions") or [None] * len(pieces)
    en_pieces = split_english(item.get("en_runs"), rule.get("enAt"), len(pieces))
    result = []
    for number, piece in enumerate(pieces):
        result.append(
            {
                "he_runs": piece,
                "en_runs": en_pieces[number],
                "instruction": False,
                "condition": None,
                "forced_condition": conditions[number] if number < len(conditions) else None,
                "label_kind": None,
                "origin": item.get("origin"),
                "inline_kind": None,
            }
        )
    return result


def split_english(en_runs, markers, count):
    if not en_runs:
        return [None] * count
    if not markers:
        return [en_runs] + [None] * (count - 1)
    raw = markup.flat_text(en_runs)
    cuts = []
    for marker in markers:
        position = raw.find(marker) if marker else -1
        cuts.append(position)
    if any(position <= 0 for position in cuts if position is not None):
        return [en_runs] + [None] * (count - 1)
    pieces = []
    remaining = en_runs
    offset = 0
    for cut in sorted(cuts):
        head, remaining = markup.split_runs_at(remaining, cut - offset)
        offset = cut
        pieces.append(head or None)
    pieces.append(remaining or None)
    while len(pieces) < count:
        pieces.append(None)
    return pieces


def load(path):
    with open(path, encoding="utf-8") as handle:
        return Rules(json.load(handle))
