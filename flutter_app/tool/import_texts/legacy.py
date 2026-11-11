import re

import markup
import segments
import tagging

LEGACY_SOURCE = "Legacy AndDaaven built-in text (OpenSiddur, CC BY-SA 3.0)"

LEGACY_FILES = (
    {
        "file": "kiddush-levana-ashkenaz.utf8",
        "output": "common/kiddush_levana.json",
        "type": "KIDDUSH_LEVANA",
        "untitledFirstSection": "קידוש לבנה",
        "titleEn": {"קידוש לבנה": "Kiddush Levana"},
    },
    {
        "file": "ester.utf8",
        "output": "common/esther.json",
        "type": "ESTHER",
        "titleEn": {"ברכות קודם המגילה": "Blessings before the Megillah", "ברכות אחר קריאת המגילה": "Blessing after the Megillah"},
    },
    {
        "file": "chanukka.utf8",
        "output": "common/chanukka.json",
        "type": "CHANUKKA",
        "titleEn": {"הדלקת נרות חנוכה": "Lighting the Chanuka candles", "מעוז צור": "Maoz Tzur"},
    },
)

MARKER = re.compile(r"^\{\{([A-Z_]+)\}\}")
LEADING_GROUP = re.compile(r"^([\[(])([^\[\]()]{1,40}?)([\])])\s*(.+)$")
LEADING_LABELLED_GROUP = re.compile(r"^([\[(])([^\[\]():]{1,30}?)\s*:\s*(.+?)\s*([\])])?$")
INLINE_AYT = re.compile(r"\((בעשי\"ת|בעשי״ת)[^()]*\)")


def extract_marker(line):
    match = MARKER.match(line)
    if not match:
        return None, line
    name = match.group(1)
    condition = name if name in tagging.CONDITIONS else None
    return condition, line[match.end():].strip()


def parse_sections(raw):
    sections = []
    for raw_section in raw.split("\u000b"):
        lines = [line.strip() for line in raw_section.split("\n")]
        condition, name = extract_marker(lines[0])
        paragraphs = []
        for line in lines[1:]:
            if not line:
                continue
            paragraph_condition, text = extract_marker(line)
            if text:
                paragraphs.append({"text": text, "condition": paragraph_condition})
        if name:
            sections.append({"title": name, "condition": condition, "paragraphs": paragraphs})
        elif sections:
            sections[-1]["paragraphs"].extend(paragraphs)
    return sections


def label_runs(text, notes, origin):
    plain_style = frozenset()
    small_style = frozenset({"small"})
    labelled = LEADING_LABELLED_GROUP.match(text)
    if labelled and len(labelled.group(2).split()) <= 4 and opposite(labelled.group(1)) == (labelled.group(4) or opposite(labelled.group(1))):
        runs = [(labelled.group(2).strip() + ":", small_style), (" ", plain_style), (labelled.group(3), plain_style)]
    else:
        group = LEADING_GROUP.match(text)
        if group and len(group.group(2).split()) <= 4 and opposite(group.group(1)) == group.group(3):
            runs = [(group.group(1) + group.group(2) + group.group(3), small_style), (" ", plain_style), (group.group(4), plain_style)]
        else:
            runs = segments.leading_label([(text, plain_style)])
    rebuilt = []
    for value, styles in runs:
        if "small" in styles:
            rebuilt.append((value, styles))
            continue
        cursor = 0
        for match in INLINE_AYT.finditer(value):
            rebuilt.append((value[cursor:match.start()], styles))
            rebuilt.append((match.group(0), styles | {"small"}))
            notes.append("%s: inline AYT substitution kept as <small>: %s" % (origin, match.group(0)))
            cursor = match.end()
        rebuilt.append((value[cursor:], styles))
    return markup.normalize_runs(rebuilt)


def opposite(bracket):
    return {"[": "]", "(": ")"}.get(bracket)


def convert(path, spec, rules, report):
    with open(path, encoding="utf-8") as handle:
        raw = handle.read().replace("\r\n", "\n")
    parsed = parse_sections(raw)
    if spec.get("untitledFirstSection") and parsed:
        first = parsed[0]
        first["paragraphs"].insert(0, {"text": first["title"], "condition": None})
        first["title"] = spec["untitledFirstSection"]
    notes = []
    sections = []
    for section in parsed:
        if not section["paragraphs"]:
            continue
        paragraphs = []
        for number, item in enumerate(section["paragraphs"]):
            origin = "%s / %s #%d" % (spec["file"], section["title"], number)
            runs = label_runs(item["text"], notes, origin)
            entry = {"he": markup.serialize(runs)}
            if item["condition"]:
                entry["condition"] = item["condition"]
            paragraphs.append(entry)
        out = {"title": section["title"]}
        title_en = spec.get("titleEn", {}).get(section["title"])
        if title_en:
            out["titleEn"] = title_en
        if section["condition"]:
            out["condition"] = section["condition"]
        out["paragraphs"] = paragraphs
        sections.append(out)
    for note in notes:
        report.note(note)
    return {"type": spec["type"], "nusach": "common", "source": LEGACY_SOURCE, "sections": sections}
