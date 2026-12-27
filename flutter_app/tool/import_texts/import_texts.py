import argparse
import collections
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import legacy
import markup
import overrides as override_rules
import sefaria
import segments
import tagging

APP_ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
REPO_ROOT = os.path.abspath(os.path.join(APP_ROOT, ".."))
OUTPUT_DIR = os.path.join(APP_ROOT, "assets", "texts")
LEGACY_DIR = os.path.join(REPO_ROOT, "app", "src", "main", "assets")
TYPES = ("SHACHARIT", "MINCHA", "MAARIV", "BERACHOT", "KIDDUSH_LEVANA", "CHANUKKA", "ESTHER")
SEFARIA_TYPES = ("SHACHARIT", "MINCHA", "MAARIV", "BERACHOT", "CHANUKKA")
FILE_NAMES = {
    "SHACHARIT": "shacharit.json",
    "MINCHA": "mincha.json",
    "MAARIV": "maariv.json",
    "BERACHOT": "berachot.json",
    "CHANUKKA": "chanukka.json",
}

NUSACHIM = (
    {
        "id": "ashkenaz",
        "name": "Ashkenaz",
        "siddur": "Siddur Ashkenaz",
        "refs": {
            "SHACHARIT": ["Siddur Ashkenaz, Weekday, Shacharit"],
            "MINCHA": ["Siddur Ashkenaz, Weekday, Minchah"],
            "MAARIV": ["Siddur Ashkenaz, Weekday, Maariv"],
            "BERACHOT": ["Siddur Ashkenaz, Berachot"],
            "CHANUKKA": ["Siddur Ashkenaz, Festivals, Chanukah"],
        },
        "additions": [
            {"tefilla": "SHACHARIT", "refs": ["Siddur Ashkenaz, Festivals, Rosh Chodesh, Hallel"], "after": "שומר ישראל", "condition": "HALLEL", "titlePrefix": "הלל"},
            {"tefilla": "SHACHARIT", "refs": ["Siddur Ashkenaz, Festivals, Rosh Chodesh, Musaf Amidah for Rosh Chodesh"], "after": "ובא לציון", "condition": "ROSH_CHODESH", "titlePrefix": "מוסף לראש חודש"},
            {"tefilla": "MINCHA", "refs": ["Siddur Ashkenaz, Weekday, Shacharit, Post Amidah, Vidui and 13 Middot"], "after": "אלוהי נצור", "condition": "TACHANUN"},
        ],
    },
    {
        "id": "sefard",
        "name": "Sefard",
        "siddur": "Siddur Sefard",
        "refs": {
            "SHACHARIT": ["Siddur Sefard, Upon Arising", "Siddur Sefard, Weekday Shacharit"],
            "MINCHA": ["Siddur Sefard, Weekday Mincha"],
            "MAARIV": ["Siddur Sefard, Weekday Maariv"],
            "BERACHOT": ["Siddur Sefard, Blessings", "Siddur Sefard, Birchat HaMazon"],
            "CHANUKKA": ["Siddur Sefard, Chanukah"],
        },
        "additions": [
            {"tefilla": "SHACHARIT", "refs": ["Siddur Sefard, Rosh Chodesh, Hallel"], "after": "שומר ישראל", "condition": "HALLEL"},
            {"tefilla": "SHACHARIT", "refs": ["Siddur Sefard, Rosh Chodesh, Mussaf"], "after": "אשרי", "condition": "ROSH_CHODESH", "until": "קַוֵּה אֶל יְהֹוָה"},
        ],
    },
    {
        "id": "edot_hamizrach",
        "name": "Edot HaMizrach",
        "siddur": "Siddur Edot HaMizrach",
        "refs": {
            "SHACHARIT": [
                "Siddur Edot HaMizrach, Preparatory Prayers",
                "Siddur Edot HaMizrach, Weekday Shacharit",
            ],
            "MINCHA": ["Siddur Edot HaMizrach, Weekday Mincha"],
            "MAARIV": ["Siddur Edot HaMizrach, Weekday Arvit"],
            "BERACHOT": [
                "Siddur Edot HaMizrach, Post Meal Blessing",
                "Siddur Edot HaMizrach, Al Hamihya",
                "Siddur Edot HaMizrach, Blessings on Enjoyments",
                "Siddur Edot HaMizrach, Assorted Blessings and Prayers",
            ],
            "CHANUKKA": ["Siddur Edot HaMizrach, Hanukkah"],
        },
        "english": False,
        "additions": [
            {"tefilla": "SHACHARIT", "refs": ["Siddur Edot HaMizrach, Rosh Hodesh, Hallel"], "after": "יהי שם", "condition": "HALLEL", "until": "יְהִי־חַסְדְּךָ֣ יְהֹוָ֣ה עָלֵ֑ינוּ"},
            {"tefilla": "SHACHARIT", "refs": ["Siddur Edot HaMizrach, Rosh Hodesh, Mussaf"], "after": "שיר של יום", "condition": "ROSH_CHODESH"},
        ],
    },
)

COMMON_FILES = {
    "KIDDUSH_LEVANA": "common/kiddush_levana.json",
    "ESTHER": "common/esther.json",
    "CHANUKKA": "common/chanukka.json",
}


class Report:
    def __init__(self):
        self.hebrew_versions = collections.defaultdict(lambda: collections.Counter())
        self.translation_versions = collections.defaultdict(lambda: collections.Counter())
        self.version_details = {}
        self.dropped_translations = []
        self.notes = []
        self.missing_leaves = []

    def note(self, *parts):
        self.notes.append(" | ".join(str(part) for part in parts))


def leaf_translation_policy(leaf_ref, parsed, rules, report):
    version = parsed["translationVersion"]
    if version is None:
        return lambda index: False, None
    english = version.get("languageFamilyName") == "english" and version.get("actualLanguage") in ("en", "")
    if not english:
        report.dropped_translations.append((leaf_ref, version["versionTitle"], version["license"], "not English"))
        return lambda index: False, None
    if not sefaria.is_permissive_license(version["license"]):
        report.dropped_translations.append((leaf_ref, version["versionTitle"], version["license"], "license not permissive"))
        return lambda index: False, None
    if parsed["translationLength"] > len(parsed["hebrew"]):
        report.dropped_translations.append(
            (leaf_ref, version["versionTitle"], version["license"], "more translation segments than Hebrew, misaligned")
        )
        return lambda index: False, None
    dropped = rules.dropped_translation_indices(leaf_ref, len(parsed["hebrew"]))
    if dropped is True:
        report.dropped_translations.append((leaf_ref, version["versionTitle"], version["license"], "override: misaligned"))
        return lambda index: False, None
    if dropped:
        report.dropped_translations.append(
            (leaf_ref, version["versionTitle"], version["license"], "override: segments %s misaligned" % compress(sorted(dropped)))
        )
    return (lambda index: index not in dropped), version


def compress(indices):
    ranges = []
    for index in indices:
        if ranges and ranges[-1][1] == index - 1:
            ranges[-1][1] = index
        else:
            ranges.append([index, index])
    return ",".join(str(a) if a == b else "%d-%d" % (a, b) for a, b in ranges)


def english_runs(text, hebrew_is_instruction):
    runs = markup.runs_of(text)
    if not markup.visible_runs(runs):
        return None
    if hebrew_is_instruction and markup.is_entirely(runs, "i"):
        runs = markup.strip_style(runs, "i")
    if hebrew_is_instruction and markup.is_entirely(runs, segments.SMALL):
        runs = markup.strip_style(runs, segments.SMALL)
    return runs


def english_leading_label(he_runs, en_runs):
    if en_runs is None or not segments.leading_small_text(he_runs):
        return en_runs
    if segments.leading_small_text(en_runs):
        return en_runs
    first = en_runs[0]
    if "i" in first[1] and first[0].rstrip().endswith(":") and len(en_runs) > 1:
        return markup.normalize_runs([(first[0], (first[1] - {"i"}) | {segments.SMALL})] + en_runs[1:])
    return en_runs


def paragraph(he_runs, en_runs, instruction, origin):
    return {
        "he_runs": he_runs,
        "en_runs": en_runs,
        "instruction": instruction,
        "condition": None,
        "label_kind": None,
        "origin": origin,
    }


def leaf_sections(leaf, parsed, keep_english, tefilla, report, ancestors):
    hebrew = parsed["hebrew"]
    joined = "".join(hebrew)
    leaf_pointed = markup.is_pointed(markup.plain(joined))
    sections = [
        {
            "title": leaf["heTitle"].strip() or leaf["title"].strip(),
            "titleEn": leaf["title"].strip(),
            "condition": None,
            "paragraphs": [],
            "ref": leaf["ref"],
            "ancestors": ancestors,
        }
    ]
    for index, he in enumerate(hebrew):
        he_runs = markup.runs_of(he)
        if not markup.visible_runs(he_runs):
            continue
        en_text = parsed["translation"][index] if keep_english(index) else None
        current = sections[-1]
        if segments.is_heading(he_runs, len(hebrew)):
            heading = markup.plain(he).strip().rstrip(":")
            heading_en = markup.plain(en_text).strip() if en_text and len(markup.plain(en_text)) < 80 else None
            if current["paragraphs"]:
                sections.append(
                    {
                        "title": heading,
                        "titleEn": heading_en or None,
                        "condition": None,
                        "paragraphs": [],
                        "ref": leaf["ref"],
                        "ancestors": ancestors,
                        "fromHeading": True,
                    }
                )
            elif current.get("fromHeading"):
                current["title"] = heading
                current["titleEn"] = heading_en or None
            continue
        origin = "%s #%d" % (leaf["ref"], index)
        notes = []
        pieces = segments.split_inline_insertions(he_runs, tefilla, notes)
        for kind, text in notes:
            report.note("inline variant left visible", origin, text)
        en_assigned = False
        expanded = []
        for piece_runs, inline_kind in pieces:
            label = tagging.label_kind(segments.leading_small_text(piece_runs)) if segments.leading_small_text(piece_runs) else inline_kind
            if label in segments.YAALEH_FRAGMENT_KINDS:
                parts = segments.split_yaaleh_continuation(piece_runs)
                expanded.append((parts[0], inline_kind))
                expanded.extend((part, None) for part in parts[1:])
            else:
                expanded.append((piece_runs, inline_kind))
        lined = []
        for piece_runs, inline_kind in expanded:
            lines = segments.split_labelled_lines(piece_runs)
            lined.append((lines[0], inline_kind))
            lined.extend((line, None) for line in lines[1:])
        for piece_runs, inline_kind in lined:
            for chunk in segments.split_on_break_after_instruction(piece_runs):
                category, runs = segments.classify(chunk, leaf_pointed)
                is_instruction = category == "instruction"
                en_runs = None
                if not en_assigned and en_text and not is_instruction:
                    en_runs = english_leading_label(runs, english_runs(en_text, False))
                    en_assigned = True
                item = paragraph(runs, en_runs, is_instruction, origin)
                item["inline_kind"] = inline_kind
                current["paragraphs"].append(item)
        if not en_assigned and en_text and current["paragraphs"]:
            last = current["paragraphs"][-1]
            if last["en_runs"] is None:
                last["en_runs"] = english_runs(en_text, last["instruction"])
    return [section for section in sections if section["paragraphs"]]


def tag_sections(sections, tefilla):
    for section in sections:
        section["condition"] = tagging.section_condition(section["title"], section.get("titleEn"), section.get("ancestors", []), tefilla)
        bodies = []
        for item in section["paragraphs"]:
            body = markup.normalize_for_match(markup.flat_text(segments.visible_body(item["he_runs"])))
            label = segments.leading_small_text(item["he_runs"])
            if item["instruction"]:
                label = markup.flat_text(item["he_runs"])
            kind = tagging.label_kind(label) if label else None
            if kind is None and item.get("inline_kind"):
                kind = item["inline_kind"]
            item["label_kind"] = kind
            item["body"] = body
            bodies.append(body if not item["instruction"] else "")
            if item.get("forced_condition"):
                item["condition"] = item["forced_condition"]
                continue
            if item["instruction"]:
                continue
            condition = tagging.label_condition(kind, body, tefilla) if kind else None
            if condition is None:
                condition = tagging.content_condition(body)
            item["condition"] = condition
        fill_yaaleh_fragments(section)
        if section["condition"] != "AVINU_MALKENU":
            for index in tagging.avinu_malkenu_runs(bodies):
                if section["paragraphs"][index]["condition"] is None:
                    section["paragraphs"][index]["condition"] = "AVINU_MALKENU"
        propagate_announcers(section, tefilla)
        tag_halacha_notes(section)


def tag_halacha_notes(section):
    items = section["paragraphs"]
    for index, item in enumerate(items):
        if not item["instruction"] or item["condition"] is not None:
            continue
        text = markup.normalize_for_match(markup.flat_text(item["he_runs"]))
        neighbours = [
            other["condition"]
            for other in items[max(0, index - 3): index] + items[index + 1: index + 2]
            if not other["instruction"] and other["condition"]
        ]
        condition = tagging.halacha_note_condition(text, neighbours)
        if condition is None and item["label_kind"] and not tagging.is_negative_announcer(text):
            allowed = tagging.announcer_conditions(item["label_kind"])
            condition = next((other for other in neighbours if other in allowed), None)
        if condition:
            item["condition"] = condition


def fill_yaaleh_fragments(section):
    items = section["paragraphs"]
    tagged = [index for index, item in enumerate(items) if item["condition"] == "YAALEH_VEYAVO" and not item["instruction"]]
    for first, last in zip(tagged, tagged[1:]):
        for index in range(first + 1, last):
            item = items[index]
            label = segments.leading_small_text(item["he_runs"])
            if item["condition"] is None and not item["instruction"] and len(item["body"]) < 60 and label and "שבת" not in label:
                item["condition"] = "YAALEH_VEYAVO"


def propagate_announcers(section, tefilla):
    items = section["paragraphs"]
    for index, item in enumerate(items):
        if not item["instruction"] or item["condition"] is not None:
            continue
        kind = item["label_kind"]
        if kind is None:
            continue
        text = markup.normalize_for_match(markup.flat_text(item["he_runs"]))
        raw = markup.normalize(markup.flat_text(item["he_runs"]))
        if len(text) > 70:
            continue
        following = next((other for other in items[index + 1:] if not other["instruction"]), None)
        immediate = items[index + 1] if index + 1 < len(items) else None
        allowed = tagging.announcer_conditions(kind)
        if following is not None and following["condition"] in allowed:
            item["condition"] = following["condition"]
            continue
        if tagging.is_negative_announcer(text):
            continue
        if immediate is not None and not immediate["instruction"] and immediate["condition"] is None and tagging.may_announce_forward(kind, raw):
            derived = tagging.label_condition(kind, immediate["body"], tefilla)
            if derived:
                immediate["condition"] = derived
                item["condition"] = derived
                continue
        item["condition"] = tagging.standalone_announcer_condition(kind, tefilla)


DAILY_OPENINGS = ("יתגדל ויתקדש", "עלינו לשבח", "אשרי יושבי ביתך", "תהלה לדוד")


def warn_daily_text_in_conditional_sections(nusach_id, tefilla, sections, report):
    for section in sections:
        if not section["condition"]:
            continue
        for item in section["paragraphs"]:
            if item["instruction"] or item["condition"]:
                continue
            body = item.get("body") or markup.normalize_for_match(markup.flat_text(item["he_runs"]))
            if body.startswith(DAILY_OPENINGS):
                report.note("daily text inside conditional section", nusach_id, tefilla, section["title"], section["condition"], body[:60])


def collect_sections(client, nusach, refs, tefilla, rules, report, counters, english):
    root = client.index(nusach["siddur"])
    leaves = []
    for ref in refs:
        node = sefaria.find_node(root, ref)
        if node is None:
            raise RuntimeError("no index node for " + ref)
        for leaf in sefaria.collect_leaves(node, ref):
            relative = leaf["ref"][len(ref):].strip(", ")
            leaf["ancestors"] = [part for part in relative.split(", ")[:-1]]
            leaves.append(leaf)
    texts = client.leaf_texts([leaf["ref"] for leaf in leaves])
    sections = []
    hebrew_titles, translation_titles = counters
    for leaf in leaves:
        body = texts.get(leaf["ref"])
        if body is None:
            report.missing_leaves.append(leaf["ref"])
            continue
        parsed = sefaria.parse_leaf(body)
        source = parsed["source"]
        hebrew_titles[source["versionTitle"]] += 1
        report.hebrew_versions[nusach["id"]][(source["versionTitle"], source["license"], source["versionSource"])] += 1
        if english:
            keep_english, translation = leaf_translation_policy(leaf["ref"], parsed, rules, report)
        else:
            keep_english, translation = (lambda index: False), None
        if translation is not None:
            translation_titles[(translation["versionTitle"], translation["license"])] += 1
            report.translation_versions[nusach["id"]][
                (translation["versionTitle"], translation["license"], translation["versionSource"])
            ] += 1
        sections.extend(leaf_sections(leaf, parsed, keep_english, tefilla, report, leaf["ancestors"]))
    return sections


def cut_until(sections, marker, report, nusach_id, tefilla):
    target = override_rules.skeleton(marker)
    kept = []
    for section in sections:
        for index, item in enumerate(section["paragraphs"]):
            if override_rules.skeleton(markup.flat_text(item["he_runs"])).startswith(target):
                dropped = len(section["paragraphs"]) - index
                report.note("addition cut before duplicate daily text", nusach_id, tefilla, section["title"], marker, "%d paragraphs dropped" % dropped)
                section["paragraphs"] = section["paragraphs"][:index]
                if section["paragraphs"]:
                    kept.append(section)
                return kept
        kept.append(section)
    report.note("addition cut marker not found", nusach_id, tefilla, marker)
    return kept


def insert_addition(sections, addition, added, report, nusach_id, tefilla):
    for section in added:
        section["condition"] = addition["condition"]
        if addition.get("titlePrefix") and not section["title"].startswith(addition["titlePrefix"]):
            section["title"] = "%s: %s" % (addition["titlePrefix"], section["title"])
    anchor = addition.get("after")
    positions = [index for index, section in enumerate(sections) if section["title"] == anchor]
    if not positions:
        report.note("addition anchor not found, appended at the end", nusach_id, tefilla, anchor)
        sections.extend(added)
        return
    at = positions[-1] + 1
    sections[at:at] = added


def build_sefaria_tefilla(client, nusach, tefilla, rules, report, english):
    counters = (collections.Counter(), collections.Counter())
    sections = collect_sections(client, nusach, nusach["refs"][tefilla], tefilla, rules, report, counters, english)
    rules.apply_structure(nusach["id"], tefilla, sections, report)
    tag_sections(sections, tefilla)
    for addition in nusach.get("additions", []):
        if addition["tefilla"] != tefilla:
            continue
        added = collect_sections(client, nusach, addition["refs"], tefilla, rules, report, counters, english)
        if addition.get("until"):
            added = cut_until(added, addition["until"], report, nusach["id"], tefilla)
        rules.apply_structure(nusach["id"], tefilla, added, report)
        tag_sections(added, tefilla)
        insert_addition(sections, addition, added, report, nusach["id"], tefilla)
    rules.apply_tags(nusach["id"], tefilla, sections, report)
    warn_daily_text_in_conditional_sections(nusach["id"], tefilla, sections, report)
    hebrew_titles, translation_titles = counters
    source = "Sefaria · %s · %s" % (nusach["siddur"], "; ".join(title.strip() for title, _ in hebrew_titles.most_common()))
    translation_source = "; ".join("%s (%s)" % (title.strip(), license_name) for (title, license_name), _ in translation_titles.most_common())
    return finish(tefilla, nusach["id"], source, translation_source or None, sections)


def finish(tefilla, nusach_id, source, translation_source, sections):
    output_sections = []
    for section in sections:
        paragraphs = []
        for item in section["paragraphs"]:
            he = markup.serialize(item["he_runs"])
            if not markup.plain(he):
                continue
            entry = {"he": he}
            if item["en_runs"]:
                en = markup.serialize(item["en_runs"])
                if markup.plain(en):
                    entry["en"] = en
            if item["condition"] and item["condition"] != section["condition"]:
                entry["condition"] = item["condition"]
            if item["instruction"]:
                entry["instruction"] = True
            paragraphs.append(entry)
        if not paragraphs:
            continue
        out = {"title": section["title"]}
        if section.get("titleEn"):
            out["titleEn"] = section["titleEn"]
        if section["condition"]:
            out["condition"] = section["condition"]
        out["paragraphs"] = paragraphs
        output_sections.append(out)
    document = {"type": tefilla, "nusach": nusach_id, "source": source}
    if translation_source:
        document["translationSource"] = translation_source
    document["sections"] = output_sections
    return document


def write_json(path, document):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    temporary = path + ".tmp"
    with open(temporary, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(document, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    os.replace(temporary, path)


def build_index():
    nusachim = []
    for nusach in NUSACHIM:
        tefillot = {}
        for tefilla in TYPES:
            if tefilla in nusach["refs"]:
                tefillot[tefilla] = "%s/%s" % (nusach["id"], FILE_NAMES[tefilla])
            else:
                tefillot[tefilla] = COMMON_FILES[tefilla]
        nusachim.append({"id": nusach["id"], "name": nusach["name"], "tefillot": tefillot})
    return {"nusachim": nusachim}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache-dir", default=sefaria.DEFAULT_CACHE_DIR)
    parser.add_argument("--offline", action="store_true")
    parser.add_argument("--output", default=OUTPUT_DIR)
    parser.add_argument("--report", default=None)
    parser.add_argument(
        "--english",
        action="append",
        default=[],
        metavar="NUSACH",
        help="bundle English for a nusach whose English is off by default",
    )
    args = parser.parse_args()

    client = sefaria.SefariaClient(args.cache_dir, offline=args.offline)
    rules = override_rules.load(os.path.join(HERE, "overrides.json"))
    report = Report()

    for nusach in NUSACHIM:
        for tefilla in SEFARIA_TYPES:
            english = nusach.get("english", True) or nusach["id"] in args.english
            document = build_sefaria_tefilla(client, nusach, tefilla, rules, report, english)
            write_json(os.path.join(args.output, nusach["id"], FILE_NAMES[tefilla]), document)
        versions = client.versions(nusach["siddur"])
        for version in versions:
            report.version_details[(nusach["id"], version.get("versionTitle", ""))] = version

    for spec in legacy.LEGACY_FILES:
        document = legacy.convert(os.path.join(LEGACY_DIR, spec["file"]), spec, rules, report)
        write_json(os.path.join(args.output, spec["output"]), document)

    write_json(os.path.join(args.output, "index.json"), build_index())
    english_off = {nusach["siddur"] for nusach in NUSACHIM if not (nusach.get("english", True) or nusach["id"] in args.english)}
    unused = [
        rule
        for rule in rules.unused()
        if not (rule["kind"] == "dropTranslation" and any(rule["ref"].startswith(siddur) for siddur in english_off))
    ]
    for rule in unused:
        report.note("override matched nothing", json.dumps(rule, ensure_ascii=False))
    if args.report:
        write_report(args.report, report)
    if unused:
        print("%d override rules matched nothing; see report" % len(unused), file=sys.stderr)


def write_report(path, report):
    lines = []
    lines.append("# Hebrew versions")
    for nusach_id, counter in report.hebrew_versions.items():
        for (title, license_name, source), count in counter.most_common():
            lines.append("%s\t%s\t%s\t%s\t%d leaves" % (nusach_id, title.strip(), license_name, source, count))
    lines.append("# Translation versions")
    for nusach_id, counter in report.translation_versions.items():
        for (title, license_name, source), count in counter.most_common():
            lines.append("%s\t%s\t%s\t%s\t%d leaves" % (nusach_id, title.strip(), license_name, source, count))
    lines.append("# Dropped translations")
    for entry in report.dropped_translations:
        lines.append("\t".join(str(part) for part in entry))
    lines.append("# Missing leaves (HTTP 404)")
    lines.extend(report.missing_leaves)
    lines.append("# Notes")
    lines.extend(report.notes)
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
