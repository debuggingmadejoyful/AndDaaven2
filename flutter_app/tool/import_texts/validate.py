import argparse
import collections
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from tagging import CONDITIONS

DEFAULT_ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "assets", "texts"))
NUSACH_IDS = ("ashkenaz", "sefard", "edot_hamizrach")
TYPES = ("SHACHARIT", "MINCHA", "MAARIV", "BERACHOT", "KIDDUSH_LEVANA", "CHANUKKA", "ESTHER")
FILE_KEYS = {"type", "nusach", "source", "translationSource", "sections"}
FILE_REQUIRED = {"type", "nusach", "source", "sections"}
SECTION_KEYS = {"title", "titleEn", "condition", "compass", "paragraphs", "group", "groupTitle", "groupTitleEn", "drawerHidden"}
PARAGRAPH_KEYS = {"he", "en", "shortHe", "shortEn", "condition", "instruction", "hidden", "heading", "weekday", "omerDay"}
GROUP_ID = re.compile(r"^[a-z0-9_]+\Z")
TAG = re.compile(r"<[^>]*>")
ALLOWED_TAG = re.compile(r"^<(/?)(b|i|small)>$|^<br>$")
ENTITY = re.compile(r"&(#\d+|#x[0-9a-fA-F]+|[a-zA-Z]+);")


class Problems:
    def __init__(self):
        self.items = []

    def add(self, where, message):
        self.items.append("%s: %s" % (where, message))


def check_markup(text, where, problems):
    stack = []
    for match in TAG.finditer(text):
        tag = match.group(0)
        allowed = ALLOWED_TAG.match(tag)
        if not allowed:
            problems.add(where, "disallowed markup %r" % tag)
            continue
        if tag == "<br>":
            continue
        closing, name = allowed.group(1), allowed.group(2)
        if closing:
            if not stack or stack[-1] != name:
                problems.add(where, "unbalanced </%s>" % name)
            else:
                stack.pop()
        else:
            if name in stack:
                problems.add(where, "nested <%s>" % name)
            stack.append(name)
    if stack:
        problems.add(where, "unclosed %s" % ",".join(stack))
    stripped = TAG.sub("", text)
    if "<" in stripped or ">" in stripped:
        problems.add(where, "stray angle bracket")
    if ENTITY.search(text):
        problems.add(where, "HTML entity left in text")
    return stripped


def check_condition(value, where, problems):
    if value is not None and value not in CONDITIONS:
        problems.add(where, "unknown condition %r" % value)


def check_file(path, relative, expected_type, expected_nusach, problems):
    with open(path, "rb") as handle:
        raw = handle.read()
    try:
        text = raw.decode("utf-8")
    except UnicodeDecodeError:
        problems.add(relative, "not UTF-8")
        return None
    if "\r" in text:
        problems.add(relative, "CR line endings")
    document = json.loads(text)
    if text != json.dumps(document, ensure_ascii=False, indent=2) + "\n":
        problems.add(relative, "not pretty-printed with 2-space indent and a trailing newline")
    if not isinstance(document, dict):
        problems.add(relative, "top level is not an object")
        return None
    extra = set(document) - FILE_KEYS
    missing = FILE_REQUIRED - set(document)
    if extra:
        problems.add(relative, "unknown keys %s" % sorted(extra))
    if missing:
        problems.add(relative, "missing keys %s" % sorted(missing))
    if document.get("type") not in TYPES:
        problems.add(relative, "unknown type %r" % document.get("type"))
    if expected_type and document.get("type") != expected_type:
        problems.add(relative, "type %r but index maps it as %s" % (document.get("type"), expected_type))
    if expected_nusach and document.get("nusach") != expected_nusach:
        problems.add(relative, "nusach %r, expected %r" % (document.get("nusach"), expected_nusach))
    for key in ("source", "translationSource"):
        if key in document and (not isinstance(document[key], str) or not document[key].strip()):
            problems.add(relative, "%s must be a non-empty string" % key)
    stats = {
        "sections": 0,
        "paragraphs": 0,
        "translated": 0,
        "instructions": 0,
        "conditions": collections.Counter(),
    }
    sections = document.get("sections")
    if not isinstance(sections, list) or not sections:
        problems.add(relative, "sections must be a non-empty list")
        return stats
    for section_index, section in enumerate(sections):
        where = "%s section %d" % (relative, section_index)
        if not isinstance(section, dict):
            problems.add(where, "not an object")
            continue
        extra = set(section) - SECTION_KEYS
        if extra:
            problems.add(where, "unknown keys %s" % sorted(extra))
        if not isinstance(section.get("title"), str) or not section["title"].strip():
            problems.add(where, "missing title")
        if "titleEn" in section and (not isinstance(section["titleEn"], str) or not section["titleEn"].strip()):
            problems.add(where, "titleEn must be a non-empty string")
        check_condition(section.get("condition"), where, problems)
        if "condition" in section and section["condition"] is None:
            problems.add(where, "condition is null; omit the key instead")
        if "compass" in section and section["compass"] is not True:
            problems.add(where, "compass must be true when present")
        if "group" in section:
            group = section["group"]
            if not isinstance(group, str) or not GROUP_ID.match(group):
                problems.add(where, "group must be a non-empty string matching ^[a-z0-9_]+$")
        if "groupTitle" in section:
            if not isinstance(section["groupTitle"], str) or not section["groupTitle"].strip():
                problems.add(where, "groupTitle must be a non-empty string")
            if "group" not in section:
                problems.add(where, "groupTitle requires group")
        if "groupTitleEn" in section:
            if not isinstance(section["groupTitleEn"], str) or not section["groupTitleEn"].strip():
                problems.add(where, "groupTitleEn must be a non-empty string")
            if "group" not in section:
                problems.add(where, "groupTitleEn requires group")
        if "drawerHidden" in section:
            if section["drawerHidden"] is not True:
                problems.add(where, "drawerHidden must be true when present")
            if "group" in section:
                problems.add(where, "drawerHidden cannot be combined with group")
        paragraphs = section.get("paragraphs")
        if not isinstance(paragraphs, list) or not paragraphs:
            problems.add(where, "paragraphs must be a non-empty list")
            continue
        stats["sections"] += 1
        for paragraph_index, paragraph in enumerate(paragraphs):
            spot = "%s paragraph %d" % (where, paragraph_index)
            if not isinstance(paragraph, dict):
                problems.add(spot, "not an object")
                continue
            extra = set(paragraph) - PARAGRAPH_KEYS
            if extra:
                problems.add(spot, "unknown keys %s" % sorted(extra))
            he = paragraph.get("he")
            if not isinstance(he, str) or not check_markup(he, spot + " he", problems).strip():
                problems.add(spot, "he is empty")
            if "en" in paragraph:
                if not isinstance(paragraph["en"], str) or not check_markup(paragraph["en"], spot + " en", problems).strip():
                    problems.add(spot, "en present but empty")
                else:
                    stats["translated"] += 1
            if "instruction" in paragraph:
                if paragraph["instruction"] is not True:
                    problems.add(spot, "instruction must be true when present")
                else:
                    stats["instructions"] += 1
            if "hidden" in paragraph:
                if paragraph["hidden"] is not True:
                    problems.add(spot, "hidden must be true when present")
                if paragraph.get("instruction") is not True:
                    problems.add(spot, "hidden is only valid on instruction paragraphs")
                if "shortHe" in paragraph or "shortEn" in paragraph:
                    problems.add(spot, "hidden cannot be combined with shortHe or shortEn")
            if "heading" in paragraph:
                if paragraph["heading"] is not True:
                    problems.add(spot, "heading must be true when present")
                if paragraph.get("instruction") is True:
                    problems.add(spot, "heading cannot be combined with instruction")
            if "shortHe" in paragraph:
                if paragraph.get("instruction") is not True:
                    problems.add(spot, "shortHe is only valid on instruction paragraphs")
                if not isinstance(paragraph["shortHe"], str) or not check_markup(paragraph["shortHe"], spot + " shortHe", problems).strip():
                    problems.add(spot, "shortHe present but empty")
            if "shortEn" in paragraph:
                if paragraph.get("instruction") is not True:
                    problems.add(spot, "shortEn is only valid on instruction paragraphs")
                if "en" not in paragraph:
                    problems.add(spot, "shortEn requires en")
                if not isinstance(paragraph["shortEn"], str) or not check_markup(paragraph["shortEn"], spot + " shortEn", problems).strip():
                    problems.add(spot, "shortEn present but empty")
            check_condition(paragraph.get("condition"), spot, problems)
            if "condition" in paragraph and paragraph["condition"] is None:
                problems.add(spot, "condition is null; omit the key instead")
            if "weekday" in paragraph:
                weekday = paragraph["weekday"]
                if isinstance(weekday, bool) or not isinstance(weekday, int) or not 1 <= weekday <= 7:
                    problems.add(spot, "weekday must be an integer 1..7")
            if "omerDay" in paragraph:
                omer_day = paragraph["omerDay"]
                if isinstance(omer_day, bool) or not isinstance(omer_day, int) or not 1 <= omer_day <= 49:
                    problems.add(spot, "omerDay must be an integer 1..49")
            effective = paragraph.get("condition") or section.get("condition")
            if effective:
                stats["conditions"][effective] += 1
            stats["paragraphs"] += 1
    return stats


def check_index(root, problems):
    path = os.path.join(root, "index.json")
    with open(path, encoding="utf-8") as handle:
        text = handle.read()
    index = json.loads(text)
    if text != json.dumps(index, ensure_ascii=False, indent=2) + "\n":
        problems.add("index.json", "not pretty-printed with 2-space indent and a trailing newline")
    if set(index) != {"nusachim"}:
        problems.add("index.json", "top level must hold exactly 'nusachim'")
    mapping = {}
    seen = []
    for position, nusach in enumerate(index.get("nusachim", [])):
        where = "index.json nusach %d" % position
        if set(nusach) != {"id", "name", "tefillot"}:
            problems.add(where, "keys must be id, name, tefillot")
        nusach_id = nusach.get("id")
        seen.append(nusach_id)
        if nusach_id not in NUSACH_IDS:
            problems.add(where, "unknown nusach id %r" % nusach_id)
        if not isinstance(nusach.get("name"), str) or not nusach["name"].strip():
            problems.add(where, "missing name")
        tefillot = nusach.get("tefillot", {})
        for tefilla in TYPES:
            if tefilla not in tefillot:
                problems.add(where, "%s does not map %s" % (nusach_id, tefilla))
        for tefilla, relative in tefillot.items():
            if tefilla not in TYPES:
                problems.add(where, "unknown type %r" % tefilla)
            if not os.path.isfile(os.path.join(root, relative)):
                problems.add(where, "%s points at missing file %s" % (tefilla, relative))
            expected_nusach = "common" if relative.startswith("common/") else nusach_id
            mapping.setdefault(relative, set()).add((tefilla, expected_nusach))
    if sorted(seen) != sorted(NUSACH_IDS) or len(seen) != len(set(seen)):
        problems.add("index.json", "nusachim must be exactly %s" % ", ".join(NUSACH_IDS))
    return mapping


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", default=DEFAULT_ROOT)
    args = parser.parse_args()
    problems = Problems()
    mapping = check_index(args.root, problems)
    files = []
    for directory, _, names in os.walk(args.root):
        for name in names:
            if name.endswith(".json") and not (directory == args.root and name == "index.json"):
                files.append(os.path.relpath(os.path.join(directory, name), args.root))
    rows = []
    unreferenced = []
    for relative in sorted(files):
        expectations = mapping.get(relative)
        if expectations is None:
            unreferenced.append(relative)
            expected_type, expected_nusach = None, ("common" if relative.startswith("common/") else relative.split("/")[0])
        else:
            types = {tefilla for tefilla, _ in expectations}
            nusachim = {nusach for _, nusach in expectations}
            expected_type = types.pop() if len(types) == 1 else None
            expected_nusach = nusachim.pop() if len(nusachim) == 1 else None
        stats = check_file(os.path.join(args.root, relative), relative, expected_type, expected_nusach, problems)
        if stats:
            rows.append((relative, stats))
    print_table(rows)
    if unreferenced:
        print()
        print("Not referenced by index.json: " + ", ".join(unreferenced))
    print()
    if problems.items:
        print("%d problems" % len(problems.items))
        for item in problems.items:
            print("  " + item)
        sys.exit(1)
    print("OK: %d files valid" % len(rows))


def print_table(rows):
    header = ("file", "sections", "paragraphs", "translated", "instructions", "conditions (paragraphs, own or section)")
    lines = [header]
    for relative, stats in rows:
        conditions = " ".join("%s=%d" % (name, stats["conditions"][name]) for name in CONDITIONS if stats["conditions"][name])
        lines.append(
            (
                relative,
                str(stats["sections"]),
                str(stats["paragraphs"]),
                str(stats["translated"]),
                str(stats["instructions"]),
                conditions or "-",
            )
        )
    widths = [max(len(line[column]) for line in lines) for column in range(5)]
    for line in lines:
        cells = [line[column].ljust(widths[column]) if column == 0 else line[column].rjust(widths[column]) for column in range(5)]
        print("  ".join(cells) + "  " + line[5])


if __name__ == "__main__":
    main()
