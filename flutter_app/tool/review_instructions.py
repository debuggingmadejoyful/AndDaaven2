import argparse
import collections
import glob
import hashlib
import http.server
import json
import os
import re
import socketserver
import subprocess
import sys
import tempfile
import urllib.parse
import webbrowser

HERE = os.path.dirname(os.path.abspath(__file__))
TEXTS_ROOT = os.path.abspath(os.path.join(HERE, "..", "assets", "texts"))
IMPORT_DIR = os.path.join(HERE, "import_texts")
sys.path.insert(0, IMPORT_DIR)

import validate as text_validator

KEY_ORDER = ("he", "en", "shortHe", "shortEn", "condition", "instruction", "hidden", "heading", "weekday", "omerDay")
TAG_RE = re.compile(r"</?(?:b|i|small)>|<br>", re.IGNORECASE)
SPACE_RE = re.compile(r"\s+")
NUSACH_ORDER = {"ashkenaz": 0, "sefard": 1, "edot_hamizrach": 2, "common": 3}
TEFILLA_ORDER = {
    "shacharit": 0,
    "mincha": 1,
    "maariv": 2,
    "berachot": 3,
    "chanukka": 4,
    "kiddush_levana": 5,
    "esther": 6,
}


def default_state_path():
    cache_home = os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache")
    return os.path.join(cache_home, "ner-tefilla-instruction-review.json")


def plain_text(markup):
    text = TAG_RE.sub(" ", markup or "")
    return SPACE_RE.sub(" ", text).strip()


def normalize(markup):
    text = plain_text(markup)
    text = text.replace("\u201c", '"').replace("\u201d", '"').replace("\u2018", "'").replace("\u2019", "'")
    return text


def group_id_for(norm_he, norm_en, short_he, short_en, hidden, heading):
    payload = "\x1f".join([norm_he, norm_en, short_he or "", short_en or "", "1" if hidden else "0", "1" if heading else "0"])
    return hashlib.sha1(payload.encode("utf-8")).hexdigest()[:12]


def base_pair_id(norm_he, norm_en):
    payload = "\x1f".join([norm_he, norm_en])
    return hashlib.sha1(payload.encode("utf-8")).hexdigest()[:12]


def ordered_paragraph(paragraph):
    result = {}
    for key in KEY_ORDER:
        if key in paragraph:
            result[key] = paragraph[key]
    for key, value in paragraph.items():
        if key not in result:
            result[key] = value
    return result


def atomic_write_json(path, document):
    content = json.dumps(document, ensure_ascii=False, indent=2) + "\n"
    directory = os.path.dirname(path)
    os.makedirs(directory, exist_ok=True)
    fd, tmp_path = tempfile.mkstemp(dir=directory, prefix=".tmp_", suffix=".json")
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as handle:
            handle.write(content)
        os.replace(tmp_path, path)
    except Exception:
        if os.path.exists(tmp_path):
            os.unlink(tmp_path)
        raise


def load_review_state(state_path):
    if not os.path.isfile(state_path):
        return {"kept": {}, "drafted": {}}
    try:
        with open(state_path, encoding="utf-8") as handle:
            data = json.load(handle)
        if isinstance(data, dict):
            kept = data.get("kept") if isinstance(data.get("kept"), dict) else {}
            drafted = data.get("drafted") if isinstance(data.get("drafted"), dict) else {}
            return {"kept": kept, "drafted": drafted}
    except (OSError, ValueError):
        pass
    return {"kept": {}, "drafted": {}}


def save_review_state(state_path, state):
    atomic_write_json(state_path, state)


def snippet(paragraph):
    if paragraph is None:
        return None
    he = plain_text(paragraph.get("he", ""))
    en = plain_text(paragraph.get("en", ""))
    return {
        "he": he[:180] + ("..." if len(he) > 180 else ""),
        "en": en[:180] + ("..." if len(en) > 180 else ""),
        "instruction": bool(paragraph.get("instruction")),
        "heading": bool(paragraph.get("heading")),
    }


def collect_groups(texts_root, state):
    kept_map = state.get("kept", {})
    drafted_map = state.get("drafted", {})
    by_key = collections.OrderedDict()
    short_he_by_norm = collections.defaultdict(collections.Counter)
    short_en_by_norm = collections.defaultdict(collections.Counter)

    paths = sorted(glob.glob(os.path.join(texts_root, "*", "*.json")))
    paths.sort(key=lambda p: (
        NUSACH_ORDER.get(os.path.basename(os.path.dirname(p)), 99),
        TEFILLA_ORDER.get(os.path.splitext(os.path.basename(p))[0], 99),
        p,
    ))

    order_counter = 0
    for path in paths:
        rel = os.path.relpath(path, texts_root).replace(os.sep, "/")
        nusach = rel.split("/")[0]
        tefilla = os.path.splitext(rel.split("/")[1])[0]
        with open(path, encoding="utf-8") as handle:
            document = json.load(handle)
        for si, section in enumerate(document.get("sections", [])):
            paragraphs = section.get("paragraphs", [])
            for pi, paragraph in enumerate(paragraphs):
                is_instruction = bool(paragraph.get("instruction"))
                is_heading = bool(paragraph.get("heading"))
                if not is_instruction and not is_heading:
                    continue
                order_counter += 1
                he = paragraph.get("he", "")
                en = paragraph.get("en", "")
                short_he = paragraph.get("shortHe", "") or ""
                short_en = paragraph.get("shortEn", "") or ""
                is_hidden = bool(paragraph.get("hidden"))
                n_he = normalize(he)
                n_en = normalize(en)
                if short_he:
                    short_he_by_norm[n_he][short_he] += 1
                if short_en:
                    short_en_by_norm[n_en][short_en] += 1
                pair_id = base_pair_id(n_he, n_en)
                key = (n_he, n_en, short_he, short_en, is_hidden, is_heading)
                if key not in by_key:
                    by_key[key] = {
                        "id": group_id_for(n_he, n_en, short_he, short_en, is_hidden, is_heading),
                        "pairId": pair_id,
                        "order": order_counter,
                        "he": he,
                        "en": en,
                        "shortHe": short_he,
                        "shortEn": short_en,
                        "hidden": is_hidden,
                        "heading": is_heading,
                        "heLen": len(n_he),
                        "enLen": len(n_en),
                        "maxLen": max(len(n_he), len(n_en)),
                        "hasEn": bool(en),
                        "kept": bool(kept_map.get(pair_id)) and not short_he and not short_en and not is_hidden and not is_heading,
                        "draft": bool(drafted_map.get(pair_id)),
                        "occurrences": [],
                        "nusachim": [],
                        "tefillot": [],
                        "normHe": n_he,
                        "normEn": n_en,
                    }
                group = by_key[key]
                if nusach not in group["nusachim"]:
                    group["nusachim"].append(nusach)
                if tefilla not in group["tefillot"]:
                    group["tefillot"].append(tefilla)
                group["occurrences"].append({
                    "file": rel,
                    "nusach": nusach,
                    "tefilla": tefilla,
                    "sectionIndex": si,
                    "paragraphIndex": pi,
                    "sectionTitle": section.get("title", ""),
                    "sectionTitleEn": section.get("titleEn", ""),
                    "condition": paragraph.get("condition") or section.get("condition") or "",
                    "prev": snippet(paragraphs[pi - 1]) if pi > 0 else None,
                    "next": snippet(paragraphs[pi + 1]) if pi + 1 < len(paragraphs) else None,
                })

    groups = []
    for group in by_key.values():
        he_counter = short_he_by_norm.get(group["normHe"])
        en_counter = short_en_by_norm.get(group["normEn"])
        he_suggestions = [
            text for text, _ in (he_counter.most_common(3) if he_counter else ())
            if text != group["shortHe"]
        ]
        en_suggestions = [
            text for text, _ in (en_counter.most_common(3) if en_counter else ())
            if text != group["shortEn"]
        ]
        group["heSuggestions"] = he_suggestions
        group["enSuggestions"] = en_suggestions
        del group["normHe"]
        del group["normEn"]
        groups.append(group)
    return groups


def validate_short_value(field_name, value):
    if not value:
        return None
    problems = text_validator.Problems()
    stripped = text_validator.check_markup(value, field_name, problems)
    if problems.items:
        return "; ".join(problems.items)
    if not stripped.strip():
        return "%s cannot be empty or markup-only" % field_name
    return None


def resolve_action(payload):
    action = payload.get("action")
    if action in ("shorten", "replace", "hide", "heading", "keep", "approve"):
        return action
    if payload.get("kept"):
        return "keep"
    return "shorten"


def apply_group_update(texts_root, state_path, payload):
    occurrences = payload.get("occurrences") or []
    pair_id = payload.get("pairId") or ""
    action = resolve_action(payload)
    scope = payload.get("scope") or "both"
    if scope not in ("both", "en", "he"):
        return False, "Invalid scope %s" % scope, None
    touch_he = scope in ("both", "he")
    touch_en = scope in ("both", "en")
    short_he = (payload.get("shortHe") or "").strip() if action in ("shorten", "replace") and touch_he else ""
    short_en = (payload.get("shortEn") or "").strip() if action in ("shorten", "replace") and touch_en else ""

    if not occurrences:
        return False, "No occurrences provided", None

    if action == "approve":
        state = load_review_state(state_path)
        state["drafted"].pop(pair_id, None)
        save_review_state(state_path, state)
        return True, "Approved draft", pair_id

    if action == "replace":
        if scope == "he" and not short_he:
            return False, "Enter replacement Hebrew text first", None
        if scope == "en" and not short_en:
            return False, "Enter replacement English text first", None
        if scope == "both" and not short_he and not short_en:
            return False, "Enter replacement Hebrew or English text first", None

    if action in ("shorten", "replace"):
        if touch_he:
            err_he = validate_short_value("shortHe", short_he)
            if err_he:
                return False, err_he, None
        if touch_en:
            err_en = validate_short_value("shortEn", short_en)
            if err_en:
                return False, err_en, None

    by_file = collections.defaultdict(list)
    for occ in occurrences:
        by_file[occ["file"]].append((occ["sectionIndex"], occ["paragraphIndex"]))

    pending_writes = []
    resulting_pair_ids = []
    for rel, spots in by_file.items():
        full_path = os.path.abspath(os.path.join(texts_root, rel))
        if not full_path.startswith(texts_root + os.sep):
            return False, "Invalid path %s" % rel, None
        with open(full_path, encoding="utf-8") as handle:
            document = json.load(handle)
        changed = False
        for si, pi in spots:
            paragraph = document["sections"][si]["paragraphs"][pi]
            if not paragraph.get("instruction") and not paragraph.get("heading"):
                return False, "%s[%d][%d] is not an instruction or heading paragraph" % (rel, si, pi), None
            if touch_en and short_en and "en" not in paragraph:
                return False, "%s[%d][%d] has no English text for shortEn" % (rel, si, pi), None
            before = json.dumps(paragraph, ensure_ascii=False, sort_keys=True)
            if action == "heading":
                paragraph.pop("instruction", None)
                paragraph.pop("hidden", None)
                paragraph.pop("shortHe", None)
                paragraph.pop("shortEn", None)
                paragraph["heading"] = True
            elif action == "hide":
                paragraph["instruction"] = True
                paragraph["hidden"] = True
                paragraph.pop("heading", None)
                paragraph.pop("shortHe", None)
                paragraph.pop("shortEn", None)
            elif action == "keep":
                paragraph["instruction"] = True
                paragraph.pop("hidden", None)
                paragraph.pop("heading", None)
                paragraph.pop("shortHe", None)
                paragraph.pop("shortEn", None)
            elif action == "replace":
                paragraph["instruction"] = True
                paragraph.pop("hidden", None)
                paragraph.pop("heading", None)
                if touch_he and short_he:
                    paragraph["he"] = short_he
                    paragraph.pop("shortHe", None)
                if touch_en and short_en:
                    paragraph["en"] = short_en
                    paragraph.pop("shortEn", None)
            else:
                paragraph["instruction"] = True
                paragraph.pop("hidden", None)
                paragraph.pop("heading", None)
                if touch_he:
                    if short_he:
                        paragraph["shortHe"] = short_he
                    else:
                        paragraph.pop("shortHe", None)
                if touch_en:
                    if short_en:
                        paragraph["shortEn"] = short_en
                    else:
                        paragraph.pop("shortEn", None)
            updated = ordered_paragraph(paragraph)
            document["sections"][si]["paragraphs"][pi] = updated
            resulting_pair_ids.append(base_pair_id(normalize(updated.get("he", "")), normalize(updated.get("en", ""))))
            after = json.dumps(updated, ensure_ascii=False, sort_keys=True)
            if before != after:
                changed = True
        if changed:
            pending_writes.append((full_path, document))

    for full_path, document in pending_writes:
        atomic_write_json(full_path, document)

    state = load_review_state(state_path)
    if scope == "both":
        state["drafted"].pop(pair_id, None)
    if action == "keep":
        state["kept"][pair_id] = True
    elif action == "replace":
        was_draft = pair_id in state["drafted"]
        state["kept"].pop(pair_id, None)
        state["drafted"].pop(pair_id, None)
        for new_pid in set(resulting_pair_ids):
            if scope == "both":
                state["kept"][new_pid] = True
                state["drafted"].pop(new_pid, None)
            elif was_draft:
                state["drafted"][new_pid] = True
    else:
        state["kept"].pop(pair_id, None)
    save_review_state(state_path, state)

    scope_label = {"both": "", "en": " English", "he": " Hebrew"}[scope]
    verb = {
        "shorten": "Saved%s" % scope_label,
        "replace": "Replaced%s" % (scope_label or " full text"),
        "hide": "Hidden",
        "heading": "Converted to heading",
        "keep": "Marked kept as-is",
    }[action]
    new_pid = resulting_pair_ids[0] if resulting_pair_ids else pair_id
    return True, "%s (%d occurrence(s) across %d file(s))" % (verb, len(occurrences), len(by_file)), new_pid


def apply_group_delete(texts_root, state_path, payload):
    occurrences = payload.get("occurrences") or []
    pair_id = payload.get("pairId") or ""
    if not occurrences:
        return False, "No occurrences provided"

    by_file = collections.defaultdict(list)
    for occ in occurrences:
        by_file[occ["file"]].append((occ["sectionIndex"], occ["paragraphIndex"]))

    pending_writes = []
    for rel, spots in by_file.items():
        full_path = os.path.abspath(os.path.join(texts_root, rel))
        if not full_path.startswith(texts_root + os.sep):
            return False, "Invalid path %s" % rel
        with open(full_path, encoding="utf-8") as handle:
            document = json.load(handle)
        by_section = collections.defaultdict(set)
        for si, pi in spots:
            paragraph = document["sections"][si]["paragraphs"][pi]
            if not paragraph.get("instruction") and not paragraph.get("heading"):
                return False, "%s[%d][%d] is not an instruction or heading paragraph" % (rel, si, pi)
            by_section[si].add(pi)
        for si, indices in by_section.items():
            section = document["sections"][si]
            if len(indices) >= len(section["paragraphs"]):
                return False, "Cannot delete all paragraphs in %s section %s" % (rel, section.get("title", si))
        for si, indices in by_section.items():
            paragraphs = document["sections"][si]["paragraphs"]
            for pi in sorted(indices, reverse=True):
                del paragraphs[pi]
        pending_writes.append((full_path, document))

    for full_path, document in pending_writes:
        atomic_write_json(full_path, document)

    state = load_review_state(state_path)
    state["kept"].pop(pair_id, None)
    state["drafted"].pop(pair_id, None)
    save_review_state(state_path, state)
    return True, "Deleted %d occurrence(s) across %d file(s)" % (len(occurrences), len(by_file))


def run_validator_script(texts_root):
    validator_path = os.path.join(IMPORT_DIR, "validate.py")
    result = subprocess.run(
        [sys.executable, validator_path, "--root", texts_root],
        capture_output=True,
        text=True,
        check=False,
    )
    output = (result.stdout or "") + (result.stderr or "")
    return result.returncode == 0, output.strip()


HTML_PAGE = r"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Ner Tefilla Instruction Review</title>
<style>
  :root {
    --bg: #fbf7ef;
    --panel: #f5efe2;
    --panel-strong: #efe7d7;
    --card: #ffffff;
    --border: #d5ccb8;
    --text: #1b1c1a;
    --muted: #5a5b50;
    --primary: #1c5f80;
    --primary-soft: #c4e4f2;
    --gold: #b5852a;
    --gold-soft: #f7e4bb;
    --ok: #2e6b4e;
    --ok-soft: #d7ede1;
    --hidden: #5c5f77;
    --hidden-soft: #e3e5ef;
    --heading: #5a3e85;
    --heading-soft: #ebe3f7;
    --err: #b3261e;
    --err-soft: #f9dedc;
  }
  * { box-sizing: border-box; }
  body {
    margin: 0;
    font-family: system-ui, -apple-system, Segoe UI, Roboto, sans-serif;
    background: var(--bg);
    color: var(--text);
    height: 100vh;
    display: flex;
    flex-direction: column;
    overflow: hidden;
  }
  header {
    background: var(--primary-soft);
    border-bottom: 1px solid var(--border);
    padding: 10px 16px;
    display: flex;
    flex-wrap: wrap;
    gap: 10px;
    align-items: center;
  }
  header h1 {
    margin: 0;
    font-size: 16px;
    color: var(--primary);
    font-weight: 700;
    margin-right: 8px;
  }
  .filters {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
    align-items: center;
    flex: 1;
  }
  select, input[type="search"] {
    padding: 5px 8px;
    border: 1px solid var(--border);
    border-radius: 6px;
    background: var(--card);
    color: var(--text);
    font-size: 13px;
  }
  input[type="search"] { width: 170px; }
  .progress-wrap {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 13px;
    color: var(--primary);
    font-weight: 600;
  }
  .progress-bar {
    width: 110px;
    height: 8px;
    background: rgba(28, 95, 128, 0.16);
    border-radius: 99px;
    overflow: hidden;
  }
  .progress-fill {
    height: 100%;
    background: var(--primary);
    transition: width 0.2s ease;
  }
  .btn {
    border: 1px solid var(--border);
    background: var(--card);
    color: var(--text);
    padding: 6px 12px;
    border-radius: 6px;
    font-size: 13px;
    font-weight: 600;
    cursor: pointer;
  }
  .btn:hover { background: var(--panel-strong); }
  .btn.primary {
    background: var(--primary);
    color: #fff;
    border-color: var(--primary);
  }
  .btn.primary:hover { filter: brightness(1.08); }
  .btn.replace-btn {
    background: var(--ok-soft);
    color: var(--ok);
    border-color: rgba(46, 107, 78, 0.35);
  }
  .btn.hidden-btn {
    background: var(--hidden-soft);
    color: var(--hidden);
    border-color: rgba(92, 95, 119, 0.35);
  }
  .btn.heading-btn {
    background: var(--heading-soft);
    color: var(--heading);
    border-color: rgba(90, 62, 133, 0.35);
  }
  .btn.danger {
    background: var(--err-soft);
    color: var(--err);
    border-color: rgba(179, 38, 30, 0.35);
  }
  .btn.subtle {
    background: var(--panel);
  }
  .btn.small {
    padding: 3px 8px;
    font-size: 12px;
    font-weight: 500;
  }
  main {
    display: flex;
    flex: 1;
    min-height: 0;
  }
  aside {
    width: 330px;
    min-width: 260px;
    border-right: 1px solid var(--border);
    background: var(--panel);
    display: flex;
    flex-direction: column;
    min-height: 0;
  }
  .list-summary {
    padding: 8px 12px;
    font-size: 12px;
    color: var(--muted);
    border-bottom: 1px solid var(--border);
    display: flex;
    justify-content: space-between;
  }
  .group-list {
    overflow-y: auto;
    flex: 1;
  }
  .group-item {
    padding: 10px 12px;
    border-bottom: 1px solid rgba(213, 204, 184, 0.65);
    cursor: pointer;
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .group-item:hover { background: var(--panel-strong); }
  .group-item.active {
    background: var(--card);
    border-left: 3px solid var(--primary);
    padding-left: 9px;
  }
  .group-top {
    display: flex;
    align-items: center;
    gap: 6px;
    font-size: 12px;
  }
  .dot {
    width: 8px;
    height: 8px;
    border-radius: 50%;
    flex-shrink: 0;
    background: var(--border);
  }
  .dot.done { background: var(--ok); }
  .dot.partial { background: var(--gold); }
  .dot.hidden { background: var(--hidden); }
  .dot.heading { background: var(--heading); }
  .dot.kept { background: var(--muted); }
  .group-title {
    font-weight: 600;
    color: var(--text);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
    flex: 1;
  }
  .badge {
    font-size: 11px;
    padding: 1px 6px;
    border-radius: 99px;
    background: var(--panel-strong);
    color: var(--muted);
    white-space: nowrap;
  }
  .badge.count { background: var(--gold-soft); color: #5c4008; }
  .badge.hidden { background: var(--hidden-soft); color: var(--hidden); }
  .badge.heading { background: var(--heading-soft); color: var(--heading); }
  .badge.draft { background: var(--gold-soft); color: #7a4e00; }
  .group-preview {
    font-size: 12px;
    color: var(--muted);
    display: -webkit-box;
    -webkit-line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }
  .detail {
    flex: 1;
    overflow-y: auto;
    padding: 18px 24px 36px;
    display: flex;
    flex-direction: column;
    gap: 14px;
    max-width: 980px;
  }
  .empty-state {
    margin: auto;
    text-align: center;
    color: var(--muted);
    font-size: 15px;
  }
  .meta-row {
    display: flex;
    flex-wrap: wrap;
    gap: 6px;
    align-items: center;
  }
  .occ-pill {
    font-size: 12px;
    padding: 4px 9px;
    border-radius: 99px;
    border: 1px solid var(--border);
    background: var(--card);
    cursor: pointer;
    color: var(--text);
  }
  .occ-pill.active {
    background: var(--primary);
    color: #fff;
    border-color: var(--primary);
  }
  .context-box {
    background: var(--panel);
    border: 1px solid var(--border);
    border-radius: 8px;
    padding: 10px 12px;
    font-size: 13px;
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 12px;
  }
  .ctx-col h4 {
    margin: 0 0 4px;
    font-size: 11px;
    text-transform: uppercase;
    letter-spacing: 0.04em;
    color: var(--muted);
  }
  .ctx-he { direction: rtl; text-align: right; color: var(--text); font-size: 14px; }
  .ctx-en { color: var(--muted); margin-top: 3px; font-size: 12px; }
  .card {
    background: var(--card);
    border: 1px solid var(--border);
    border-radius: 10px;
    padding: 14px 16px;
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .card-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
  }
  .card-label {
    font-size: 12px;
    font-weight: 700;
    text-transform: uppercase;
    letter-spacing: 0.04em;
    color: var(--primary);
  }
  .char-note {
    font-size: 12px;
    color: var(--muted);
  }
  .full-text {
    background: var(--bg);
    border: 1px solid rgba(213, 204, 184, 0.7);
    border-radius: 6px;
    padding: 10px 12px;
    line-height: 1.55;
    font-size: 15px;
    color: var(--text);
  }
  .full-text.rtl {
    direction: rtl;
    text-align: right;
    font-size: 18px;
    line-height: 1.6;
  }
  textarea {
    width: 100%;
    min-height: 62px;
    padding: 9px 11px;
    border: 1px solid var(--border);
    border-radius: 6px;
    font-family: inherit;
    font-size: 15px;
    line-height: 1.45;
    resize: vertical;
    color: var(--text);
    background: #fff;
  }
  textarea:focus {
    outline: 2px solid var(--primary);
    border-color: var(--primary);
  }
  textarea.rtl {
    direction: rtl;
    text-align: right;
    font-size: 17px;
  }
  .preview-line {
    font-size: 13px;
    color: var(--muted);
    background: var(--panel);
    border-radius: 6px;
    padding: 6px 10px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
  }
  .preview-line.rtl {
    direction: rtl;
    font-size: 15px;
  }
  .chev {
    color: var(--primary);
    font-weight: 700;
    flex-shrink: 0;
  }
  .suggestions {
    display: flex;
    flex-wrap: wrap;
    gap: 6px;
    align-items: center;
  }
  .suggestion-chip {
    border: 1px dashed var(--primary);
    background: var(--primary-soft);
    color: var(--text);
    padding: 3px 8px;
    border-radius: 6px;
    font-size: 12px;
    cursor: pointer;
  }
  .card-actions {
    display: flex;
    gap: 8px;
    align-items: center;
    justify-content: flex-end;
  }
  .actions {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
    align-items: center;
    padding-top: 4px;
  }
  .shortcut-row {
    font-size: 11px;
    color: var(--muted);
  }
  .spacer { flex: 1; }
  .toast {
    position: fixed;
    bottom: 16px;
    right: 20px;
    padding: 10px 14px;
    border-radius: 8px;
    font-size: 13px;
    font-weight: 600;
    box-shadow: 0 4px 16px rgba(0, 0, 0, 0.14);
    display: none;
    max-width: 520px;
    white-space: pre-wrap;
  }
  .toast.ok { background: var(--ok-soft); color: var(--ok); border: 1px solid var(--ok); }
  .toast.err { background: var(--err-soft); color: var(--err); border: 1px solid var(--err); }
</style>
</head>
<body>
<header>
  <h1>Instruction Review</h1>
  <div class="filters">
    <select id="minLen" title="Minimum character length">
      <option value="0">All lengths</option>
      <option value="60">&gt; 60 chars</option>
      <option value="80" selected>&gt; 80 chars</option>
      <option value="100">&gt; 100 chars</option>
      <option value="120">&gt; 120 chars</option>
      <option value="150">&gt; 150 chars</option>
    </select>
    <select id="nusachFilter">
      <option value="all">All nusachim</option>
      <option value="ashkenaz">Ashkenaz</option>
      <option value="sefard">Sefard</option>
      <option value="edot_hamizrach">Edot HaMizrach</option>
    </select>
    <select id="tefillaFilter">
      <option value="all">All tefillot</option>
      <option value="shacharit">Shacharit</option>
      <option value="mincha">Mincha</option>
      <option value="maariv">Maariv</option>
      <option value="berachot">Berachot</option>
      <option value="chanukka">Chanukka</option>
      <option value="kiddush_levana">Kiddush Levana</option>
    </select>
    <select id="statusFilter">
      <option value="remaining">Remaining</option>
      <option value="draft">Drafts to review</option>
      <option value="all">All</option>
      <option value="shortened">Shortened</option>
      <option value="hidden">Hidden</option>
      <option value="heading">Headings</option>
      <option value="kept">Kept as-is</option>
      <option value="needs_en">Needs English</option>
      <option value="needs_he">Needs Hebrew</option>
    </select>
    <select id="sortOrder">
      <option value="longest">Longest first</option>
      <option value="prayer">Prayer order</option>
      <option value="repeated">Most repeated</option>
    </select>
    <input id="searchBox" type="search" placeholder="Search text or section...">
  </div>
  <div class="progress-wrap">
    <span id="progressText">0 / 0</span>
    <div class="progress-bar"><div class="progress-fill" id="progressFill" style="width:0%"></div></div>
  </div>
  <button class="btn" id="validateBtn">Validate JSON</button>
</header>

<main>
  <aside>
    <div class="list-summary">
      <span id="listCount">0 groups</span>
      <span id="occCount">0 paragraphs</span>
    </div>
    <div class="group-list" id="groupList"></div>
  </aside>
  <section class="detail" id="detailPane">
    <div class="empty-state">Loading instructions...</div>
  </section>
</main>

<div class="toast" id="toast"></div>

<script>
const state = {
  groups: [],
  filtered: [],
  selectedId: null,
  selectedOccIdx: 0,
};

function effectiveThreshold() {
  const minLen = Number(document.getElementById('minLen').value);
  return minLen > 0 ? minLen : 80;
}

function statusOf(g) {
  if (g.heading) return 'heading';
  if (g.hidden) return 'hidden';
  if (g.kept) return 'kept';
  const threshold = effectiveThreshold();
  const needsHe = g.heLen > threshold && !g.shortHe;
  const needsEn = g.hasEn && g.enLen > threshold && !g.shortEn;
  if (g.shortHe || g.shortEn) {
    if (needsHe || needsEn) return 'partial';
    return 'done';
  }
  return 'todo';
}

function showToast(msg, ok = true) {
  const el = document.getElementById('toast');
  el.textContent = msg;
  el.className = 'toast ' + (ok ? 'ok' : 'err');
  el.style.display = 'block';
  clearTimeout(el._timer);
  el._timer = setTimeout(() => { el.style.display = 'none'; }, ok ? 2600 : 6000);
}

function escapeHtml(s) {
  return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

function renderAllowedMarkup(raw) {
  const escaped = escapeHtml(raw || '');
  return escaped
    .replace(/&lt;(\/?)(b|i|small)&gt;/gi, '<$1$2>')
    .replace(/&lt;br&gt;/gi, '<br>');
}

function matchesBaseFilters(g) {
  const minLen = Number(document.getElementById('minLen').value);
  const nusach = document.getElementById('nusachFilter').value;
  const tefilla = document.getElementById('tefillaFilter').value;
  const query = document.getElementById('searchBox').value.trim().toLowerCase();
  if (minLen > 0 && g.maxLen <= minLen) return false;
  if (nusach !== 'all' && !g.nusachim.includes(nusach)) return false;
  if (tefilla !== 'all' && !g.tefillot.includes(tefilla)) return false;
  if (query) {
    const haystack = [
      g.he, g.en, g.shortHe, g.shortEn,
      ...g.occurrences.map(o => o.sectionTitle + ' ' + o.sectionTitleEn + ' ' + o.file)
    ].join(' ').toLowerCase();
    if (!haystack.includes(query)) return false;
  }
  return true;
}

function applyFilters(preserveSelection = true) {
  const statusFilter = document.getElementById('statusFilter').value;
  const sortOrder = document.getElementById('sortOrder').value;
  const threshold = effectiveThreshold();

  const base = state.groups.filter(matchesBaseFilters);
  const doneCount = base.filter(g => {
    const s = statusOf(g);
    return s === 'done' || s === 'kept' || s === 'hidden' || s === 'heading';
  }).length;
  document.getElementById('progressText').textContent = `${doneCount} / ${base.length} done`;
  document.getElementById('progressFill').style.width = base.length ? `${Math.round((doneCount / base.length) * 100)}%` : '0%';

  let list = base.filter(g => {
    const s = statusOf(g);
    if (statusFilter === 'remaining') return s === 'todo' || s === 'partial';
    if (statusFilter === 'draft') return Boolean(g.draft);
    if (statusFilter === 'shortened') return Boolean(g.shortHe || g.shortEn);
    if (statusFilter === 'hidden') return s === 'hidden';
    if (statusFilter === 'heading') return s === 'heading';
    if (statusFilter === 'kept') return s === 'kept';
    if (statusFilter === 'needs_en') return !g.hidden && !g.heading && !g.kept && g.hasEn && g.enLen > threshold && !g.shortEn;
    if (statusFilter === 'needs_he') return !g.hidden && !g.heading && !g.kept && g.heLen > threshold && !g.shortHe;
    return true;
  });

  if (sortOrder === 'longest') {
    list.sort((a, b) => b.maxLen - a.maxLen || a.order - b.order);
  } else if (sortOrder === 'repeated') {
    list.sort((a, b) => b.occurrences.length - a.occurrences.length || b.maxLen - a.maxLen);
  } else {
    list.sort((a, b) => a.order - b.order);
  }

  state.filtered = list;
  const totalOcc = list.reduce((sum, g) => sum + g.occurrences.length, 0);
  document.getElementById('listCount').textContent = `${list.length} groups`;
  document.getElementById('occCount').textContent = `${totalOcc} paragraphs`;

  if (!preserveSelection || !list.some(g => g.id === state.selectedId)) {
    state.selectedId = list.length ? list[0].id : null;
    state.selectedOccIdx = 0;
  }
  renderList();
  renderDetail();
}

function renderList() {
  const container = document.getElementById('groupList');
  container.innerHTML = '';
  for (const g of state.filtered) {
    const el = document.createElement('div');
    el.className = 'group-item' + (g.id === state.selectedId ? ' active' : '');
    const st = statusOf(g);
    const first = g.occurrences[0];
    const title = first.sectionTitleEn ? `${first.sectionTitleEn} · ${first.sectionTitle}` : first.sectionTitle;
    const preview = g.en || g.he;
    const roleBadge = g.heading
      ? '<span class="badge heading">heading</span>'
      : g.hidden
        ? '<span class="badge hidden">hidden</span>'
        : '';
    const draftBadge = g.draft ? '<span class="badge draft">draft</span>' : '';
    el.innerHTML = `
      <div class="group-top">
        <span class="dot ${st}"></span>
        <span class="group-title">${escapeHtml(title)}</span>
        ${draftBadge}
        ${roleBadge}
        ${g.occurrences.length > 1 ? `<span class="badge count">${g.occurrences.length}&times;</span>` : ''}
        <span class="badge">${g.maxLen}c</span>
      </div>
      <div class="group-preview">${escapeHtml(preview.replace(/<[^>]+>/g, ' '))}</div>
    `;
    el.addEventListener('click', () => {
      state.selectedId = g.id;
      state.selectedOccIdx = 0;
      renderList();
      renderDetail();
    });
    container.appendChild(el);
  }
}

function renderDetail() {
  const pane = document.getElementById('detailPane');
  const g = state.filtered.find(item => item.id === state.selectedId);
  if (!g) {
    pane.innerHTML = '<div class="empty-state">No instructions match the current filter.</div>';
    return;
  }
  if (state.selectedOccIdx >= g.occurrences.length) state.selectedOccIdx = 0;
  const occ = g.occurrences[state.selectedOccIdx];
  const threshold = effectiveThreshold();

  const occPills = g.occurrences.map((o, idx) => {
    const label = `${o.nusach}/${o.tefilla} · ${o.sectionTitle}`;
    return `<button class="occ-pill ${idx === state.selectedOccIdx ? 'active' : ''}" data-occ="${idx}">${escapeHtml(label)}</button>`;
  }).join('');

  const ctxBlock = (label, item) => {
    if (!item) return `<div class="ctx-col"><h4>${label}</h4><div class="ctx-en">Section boundary</div></div>`;
    const tag = item.heading ? ' (heading)' : item.instruction ? ' (instruction)' : '';
    return `<div class="ctx-col">
      <h4>${label}${tag}</h4>
      <div class="ctx-he">${escapeHtml(item.he)}</div>
      ${item.en ? `<div class="ctx-en">${escapeHtml(item.en)}</div>` : ''}
    </div>`;
  };

  const stateBadge = [
    g.draft ? '<span class="badge draft">Draft (unreviewed)</span>' : '',
    g.heading
      ? '<span class="badge heading">Currently a heading</span>'
      : g.hidden
        ? '<span class="badge hidden">Currently hidden (peekable on long-press)</span>'
        : '',
  ].filter(Boolean).join('');

  const enCard = g.hasEn ? `
    <div class="card">
      <div class="card-head">
        <span class="card-label">English</span>
        <span class="char-note">${g.enLen} chars${g.enLen <= threshold ? ' (short)' : ''}</span>
      </div>
      <div class="full-text">${renderAllowedMarkup(g.en)}</div>
      ${g.enSuggestions.length ? `<div class="suggestions"><span class="char-note">Reuse:</span>${
        g.enSuggestions.map(s => `<button type="button" class="suggestion-chip" data-fill-en="${escapeHtml(s)}">${escapeHtml(s)}</button>`).join('')
      }</div>` : ''}
      <textarea id="shortEn" placeholder="Short English instruction (leave blank to show full English)...">${escapeHtml(g.shortEn)}</textarea>
      <div class="preview-line" id="enPreview">
        <span id="enPreviewText"></span>
        <span class="chev">&#9662;</span>
      </div>
      <div class="card-actions">
        <button type="button" class="btn small" id="saveEnBtn">Save English</button>
        <button type="button" class="btn small replace-btn" id="replaceEnBtn">Replace English</button>
      </div>
    </div>
  ` : '';

  const heCard = `
    <div class="card">
      <div class="card-head">
        <span class="card-label">Hebrew</span>
        <span class="char-note">${g.heLen} chars${g.heLen <= threshold ? ' (short)' : ''}</span>
      </div>
      <div class="full-text rtl">${renderAllowedMarkup(g.he)}</div>
      ${g.heSuggestions.length ? `<div class="suggestions"><span class="char-note">Reuse:</span>${
        g.heSuggestions.map(s => `<button type="button" class="suggestion-chip" data-fill-he="${escapeHtml(s)}">${escapeHtml(s)}</button>`).join('')
      }</div>` : ''}
      <textarea id="shortHe" class="rtl" dir="rtl" placeholder="הוראה קצרה בעברית (השאר ריק כדי להציג את הטקסט המלא)...">${escapeHtml(g.shortHe)}</textarea>
      <div class="preview-line rtl" id="hePreview">
        <span id="hePreviewText"></span>
        <span class="chev">&#9662;</span>
      </div>
      <div class="card-actions">
        <button type="button" class="btn small" id="saveHeBtn">Save Hebrew</button>
        <button type="button" class="btn small replace-btn" id="replaceHeBtn">Replace Hebrew</button>
      </div>
    </div>
  `;

  pane.innerHTML = `
    <div class="meta-row">
      ${occPills}
      ${occ.condition ? `<span class="badge">${escapeHtml(occ.condition)}</span>` : ''}
      ${stateBadge}
    </div>
    <div class="context-box">
      ${ctxBlock('Before', occ.prev)}
      ${ctxBlock('After', occ.next)}
    </div>
    ${enCard}
    ${heCard}
    <div class="actions">
      <button class="btn primary" id="saveNextBtn">${g.draft && (g.hidden || g.heading) ? 'Approve &amp; Next' : 'Save &amp; Next'}</button>
      <button class="btn replace-btn" id="replaceBtn" title="Overwrite full instruction text with your short text (no expand chevron)">Replace &amp; Next</button>
      <button class="btn hidden-btn" id="hideBtn">Hide &amp; Next</button>
      <button class="btn heading-btn" id="headingBtn">Heading &amp; Next</button>
      <button class="btn subtle" id="keepBtn">${g.kept ? 'Kept as-is' : 'Keep as-is & Next'}</button>
      <button class="btn danger" id="deleteBtn">Delete</button>
      <span class="spacer"></span>
      <button class="btn small" id="prevBtn">&larr; Prev</button>
      <button class="btn small" id="nextBtn">Next &rarr;</button>
    </div>
    <div class="shortcut-row">
      Ctrl+Enter save/approve &middot; Alt+R replace full text &middot; Alt+H hide &middot; Alt+T heading &middot; Alt+K keep as-is &middot; Alt+D delete &middot; Alt+&larr;/&rarr; navigate
    </div>
  `;

  pane.querySelectorAll('[data-occ]').forEach(btn => {
    btn.addEventListener('click', () => {
      state.selectedOccIdx = Number(btn.dataset.occ);
      renderDetail();
    });
  });

  const enInput = document.getElementById('shortEn');
  const heInput = document.getElementById('shortHe');

  const updatePreviews = () => {
    if (enInput) {
      const val = enInput.value.trim();
      const box = document.getElementById('enPreview');
      box.style.display = val ? 'flex' : 'none';
      document.getElementById('enPreviewText').innerHTML = renderAllowedMarkup(val);
    }
    if (heInput) {
      const val = heInput.value.trim();
      const box = document.getElementById('hePreview');
      box.style.display = val ? 'flex' : 'none';
      document.getElementById('hePreviewText').innerHTML = renderAllowedMarkup(val);
    }
  };
  updatePreviews();
  if (enInput) enInput.addEventListener('input', updatePreviews);
  if (heInput) heInput.addEventListener('input', updatePreviews);

  pane.querySelectorAll('[data-fill-en]').forEach(btn => {
    btn.addEventListener('click', () => {
      enInput.value = btn.dataset.fillEn;
      updatePreviews();
      enInput.focus();
    });
  });
  pane.querySelectorAll('[data-fill-he]').forEach(btn => {
    btn.addEventListener('click', () => {
      heInput.value = btn.dataset.fillHe;
      updatePreviews();
      heInput.focus();
    });
  });

  const saveEnBtn = document.getElementById('saveEnBtn');
  const replaceEnBtn = document.getElementById('replaceEnBtn');
  if (saveEnBtn) saveEnBtn.addEventListener('click', () => updateCurrent('shorten', false, 'en'));
  if (replaceEnBtn) replaceEnBtn.addEventListener('click', () => updateCurrent('replace', false, 'en'));
  document.getElementById('saveHeBtn').addEventListener('click', () => updateCurrent('shorten', false, 'he'));
  document.getElementById('replaceHeBtn').addEventListener('click', () => updateCurrent('replace', false, 'he'));

  document.getElementById('saveNextBtn').addEventListener('click', () => saveOrApprove());
  document.getElementById('replaceBtn').addEventListener('click', () => updateCurrent('replace', true));
  document.getElementById('hideBtn').addEventListener('click', () => updateCurrent('hide', true));
  document.getElementById('headingBtn').addEventListener('click', () => updateCurrent('heading', true));
  document.getElementById('keepBtn').addEventListener('click', () => updateCurrent('keep', true));
  document.getElementById('deleteBtn').addEventListener('click', () => deleteCurrent());
  document.getElementById('prevBtn').addEventListener('click', () => moveSelection(-1));
  document.getElementById('nextBtn').addEventListener('click', () => moveSelection(1));
}

function saveOrApprove() {
  const g = state.filtered.find(item => item.id === state.selectedId);
  if (!g) return;
  const shortEnEl = document.getElementById('shortEn');
  const shortHeEl = document.getElementById('shortHe');
  const hasTyped = Boolean((shortEnEl && shortEnEl.value.trim()) || (shortHeEl && shortHeEl.value.trim()));
  if (g.draft && (g.hidden || g.heading) && !hasTyped) {
    updateCurrent('approve', true);
    return;
  }
  updateCurrent('shorten', true);
}

function moveSelection(delta) {
  const idx = state.filtered.findIndex(g => g.id === state.selectedId);
  if (idx === -1) return;
  const next = idx + delta;
  if (next >= 0 && next < state.filtered.length) {
    state.selectedId = state.filtered[next].id;
    state.selectedOccIdx = 0;
    renderList();
    renderDetail();
  }
}

async function updateCurrent(action, advance, scope = 'both') {
  const idx = state.filtered.findIndex(g => g.id === state.selectedId);
  const g = state.filtered[idx];
  if (!g) return;
  const nextCandidate = state.filtered[idx + 1]?.id || state.filtered[idx - 1]?.id || null;
  const shortEnEl = document.getElementById('shortEn');
  const shortHeEl = document.getElementById('shortHe');
  const preservedHe = scope === 'en' && shortHeEl ? shortHeEl.value : null;
  const preservedEn = scope === 'he' && shortEnEl ? shortEnEl.value : null;
  const shortEn = (action === 'shorten' || action === 'replace') && shortEnEl ? shortEnEl.value.trim() : '';
  const shortHe = (action === 'shorten' || action === 'replace') && shortHeEl ? shortHeEl.value.trim() : '';

  const resp = await fetch('/api/update', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      action,
      scope,
      pairId: g.pairId,
      occurrences: g.occurrences.map(o => ({
        file: o.file,
        sectionIndex: o.sectionIndex,
        paragraphIndex: o.paragraphIndex,
      })),
      shortHe,
      shortEn,
    }),
  });
  const data = await resp.json();
  if (!resp.ok || !data.ok) {
    showToast(data.message || 'Update failed', false);
    return;
  }
  showToast(data.message, true);
  await reloadGroups(advance ? nextCandidate : null, data.pairId || g.pairId);
  if (!advance) {
    const newHeEl = document.getElementById('shortHe');
    const newEnEl = document.getElementById('shortEn');
    if (preservedHe !== null && newHeEl) {
      newHeEl.value = preservedHe;
      newHeEl.dispatchEvent(new Event('input'));
    }
    if (preservedEn !== null && newEnEl) {
      newEnEl.value = preservedEn;
      newEnEl.dispatchEvent(new Event('input'));
    }
  }
}

async function deleteCurrent() {
  const idx = state.filtered.findIndex(g => g.id === state.selectedId);
  const g = state.filtered[idx];
  if (!g) return;
  const files = new Set(g.occurrences.map(o => o.file));
  const msg = `Delete this paragraph from ${g.occurrences.length} location(s) across ${files.size} file(s)?`;
  if (!window.confirm(msg)) return;
  const nextCandidate = state.filtered[idx + 1]?.id || state.filtered[idx - 1]?.id || null;

  const resp = await fetch('/api/delete', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      pairId: g.pairId,
      occurrences: g.occurrences.map(o => ({
        file: o.file,
        sectionIndex: o.sectionIndex,
        paragraphIndex: o.paragraphIndex,
      })),
    }),
  });
  const data = await resp.json();
  if (!resp.ok || !data.ok) {
    showToast(data.message || 'Delete failed', false);
    return;
  }
  showToast(data.message, true);
  await reloadGroups(nextCandidate, null);
}

async function reloadGroups(preferredId = null, fallbackPairId = null) {
  const resp = await fetch('/api/groups');
  const data = await resp.json();
  state.groups = data.groups;
  if (preferredId && state.groups.some(g => g.id === preferredId)) {
    state.selectedId = preferredId;
  } else if (fallbackPairId) {
    const found = state.groups.find(g => g.pairId === fallbackPairId);
    if (found) state.selectedId = found.id;
  }
  applyFilters(true);
}

document.getElementById('validateBtn').addEventListener('click', async () => {
  const resp = await fetch('/api/validate', { method: 'POST' });
  const data = await resp.json();
  showToast(data.output || (data.ok ? 'All files valid' : 'Validation failed'), data.ok);
});

for (const id of ['minLen', 'nusachFilter', 'tefillaFilter', 'statusFilter', 'sortOrder']) {
  document.getElementById(id).addEventListener('change', () => applyFilters(false));
}
document.getElementById('searchBox').addEventListener('input', () => applyFilters(false));

document.addEventListener('keydown', (e) => {
  if ((e.ctrlKey || e.metaKey) && e.key === 'Enter') {
    e.preventDefault();
    saveOrApprove();
  } else if (e.altKey && e.key.toLowerCase() === 'r') {
    e.preventDefault();
    updateCurrent('replace', true);
  } else if (e.altKey && e.key.toLowerCase() === 'h') {
    e.preventDefault();
    updateCurrent('hide', true);
  } else if (e.altKey && e.key.toLowerCase() === 't') {
    e.preventDefault();
    updateCurrent('heading', true);
  } else if (e.altKey && e.key.toLowerCase() === 'k') {
    e.preventDefault();
    updateCurrent('keep', true);
  } else if (e.altKey && e.key.toLowerCase() === 'd') {
    e.preventDefault();
    deleteCurrent();
  } else if (e.altKey && e.key === 'ArrowRight') {
    e.preventDefault();
    moveSelection(1);
  } else if (e.altKey && e.key === 'ArrowLeft') {
    e.preventDefault();
    moveSelection(-1);
  }
});

reloadGroups();
</script>
</body>
</html>
"""


class ReviewHandler(http.server.BaseHTTPRequestHandler):
    texts_root = TEXTS_ROOT
    state_path = default_state_path()

    def log_message(self, format, *args):
        return

    def _send_json(self, code, payload):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/":
            body = HTML_PAGE.encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        if parsed.path == "/api/groups":
            state = load_review_state(self.state_path)
            groups = collect_groups(self.texts_root, state)
            self._send_json(200, {"groups": groups})
            return
        self.send_error(404)

    def do_POST(self):
        parsed = urllib.parse.urlparse(self.path)
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length) if length > 0 else b"{}"
        try:
            payload = json.loads(raw.decode("utf-8"))
        except ValueError:
            self._send_json(400, {"ok": False, "message": "Invalid JSON"})
            return
        if parsed.path == "/api/update":
            ok, message, new_pair_id = apply_group_update(self.texts_root, self.state_path, payload)
            self._send_json(200 if ok else 400, {"ok": ok, "message": message, "pairId": new_pair_id})
            return
        if parsed.path == "/api/delete":
            ok, message = apply_group_delete(self.texts_root, self.state_path, payload)
            self._send_json(200 if ok else 400, {"ok": ok, "message": message})
            return
        if parsed.path == "/api/validate":
            ok, output = run_validator_script(self.texts_root)
            self._send_json(200, {"ok": ok, "output": output})
            return
        self.send_error(404)


class ReusableTCPServer(socketserver.TCPServer):
    allow_reuse_address = True


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", default=TEXTS_ROOT)
    parser.add_argument("--state", default=default_state_path())
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--no-open", action="store_true")
    args = parser.parse_args()

    ReviewHandler.texts_root = os.path.abspath(args.root)
    ReviewHandler.state_path = os.path.abspath(args.state)

    url = "http://127.0.0.1:%d" % args.port
    with ReusableTCPServer(("127.0.0.1", args.port), ReviewHandler) as server:
        print("Ner Tefilla instruction review running at %s" % url, flush=True)
        print("Texts root: %s" % ReviewHandler.texts_root, flush=True)
        print("Review state: %s" % ReviewHandler.state_path, flush=True)
        print("Press Ctrl+C to stop.", flush=True)
        if not args.no_open:
            webbrowser.open(url)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
