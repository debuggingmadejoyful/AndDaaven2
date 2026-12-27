# Flutter rewrite plan

The Kotlin app under `app/` is the reference implementation. The Flutter app under
`flutter_app/` replaces it and must look and behave the same on Android, except for the
deliberate changes below. iOS comes after Android parity. Read the repo-root `CLAUDE.md`
for how the Kotlin app works.

## Deliberate changes from the Kotlin app

1. No Sefaria downloading at runtime. No network code in the app at all. Every text is a
   bundled JSON asset. A build-time import tool produced the first version of those
   files from Sefaria and from the legacy `.utf8` assets. From then on the JSON files are
   the source of truth and are edited by hand.
2. There is no "text source" choice any more. The user picks a nusach (Ashkenaz, Sefard,
   Edot HaMizrach). The first-launch dialog becomes a nusach chooser.
3. Items not said today are hidden completely (paragraphs and whole sections, and hidden
   sections also disappear from the section-jump drawer). Items that are said today
   render as ordinary text with no chip, no tick and no tinted background. The only
   surviving decorations are bold for recently switched rain texts and the Omer day
   banner. With the "Smart insertions" preference off, everything is shown plainly.
4. Instructions (halachic directions such as "on fast days the chazzan says", "bow
   here", "in winter") are hidden by default. A preference "Show instructions" (default
   off) shows them all. With it off, long-pressing a paragraph that has instructions
   opens a context menu with "Show instructions", which reveals them for that paragraph
   only (and "Hide instructions" to undo). The reveal is in-memory state.
5. MINCHA_FAST is dropped as a separate tefilla. Regular Mincha carries the fast-day
   insertions through conditions.

## Content schema

`assets/texts/index.json`

```json
{
  "nusachim": [
    {
      "id": "ashkenaz",
      "name": "Ashkenaz",
      "tefillot": { "SHACHARIT": "ashkenaz/shacharit.json", "KIDDUSH_LEVANA": "common/kiddush_levana.json" }
    }
  ]
}
```

Nusach ids are `ashkenaz`, `sefard`, `edot_hamizrach`. Tefilla types are `SHACHARIT`,
`MINCHA`, `MAARIV`, `BERACHOT`, `KIDDUSH_LEVANA`, `CHANUKKA`, `ESTHER`. Every nusach maps
every type to a file. Where a nusach has no text of its own the map points at a shared
file under `common/`.

A tefilla file:

```json
{
  "type": "SHACHARIT",
  "nusach": "ashkenaz",
  "source": "Sefaria · Siddur Ashkenaz · <version title>",
  "translationSource": "<version title> (<license>)",
  "sections": [
    {
      "title": "<Hebrew section title>",
      "titleEn": "<English title, optional>",
      "condition": "TACHANUN",
      "paragraphs": [
        { "he": "...", "en": "...", "condition": "YAALEH_VEYAVO" },
        { "he": "...", "en": "...", "instruction": true }
      ]
    }
  ]
}
```

- `condition` is optional on sections and paragraphs. Values are the names of the
  `TefillaCondition` enum in the Kotlin app. A paragraph's condition wins over its
  section's.
- `en` is optional.
- `instruction: true` marks a paragraph that is purely an instruction. The UI attaches
  it to the next non-instruction paragraph in the section (the previous one if it is the
  last) for the long-press reveal.
- `he` and `en` may contain only this inline markup: `<b>`, `<i>`, `<small>`, `<br>`.
  `<small>` means an inline instruction and is hidden along with instruction paragraphs.
  The importer strips or converts every other tag and all HTML entities.
- Files are pretty-printed UTF-8 with 2-space indent and LF endings so diffs of hand
  edits stay readable.

## Architecture

- Flutter stable, Material 3, Dart null safety. App id `tech.debuggingmadejoyful.davening`.
- State: `flutter_riverpod`. Preferences: `shared_preferences`. Navigation: plain
  `Navigator` with a drawer, no router package.
- Calendar and zmanim: the `kosher_dart` package (Dart port of KosherJava). If it lacks
  `TefilaRules`, port the needed predicates from KosherJava into `lib/data/liturgy/`.
- Location: `geolocator` (coarse, requested only from the Zmanim screen), plus the 51
  offline city presets. Time zones: `timezone` package.
- Layout of `lib/`: `data/tefilla`, `data/liturgy`, `data/calendar`, `data/preferences`,
  `ui/theme`, `ui/home`, `ui/tefilla`, `ui/preferences`, `ui/zmanim`, `ui/components`,
  `app.dart`, `main.dart`.
- Unit tests port the Kotlin tests (`LiturgyEngineTest`, `JewishDateProviderTest`,
  content loading) to `test/`.

## Rules for everyone working on this

- No comments in code of any kind. Names carry the meaning.
- Do not commit. The project manager commits.
- Stay inside the files you were assigned.
- `flutter analyze` must be clean and `flutter test` must pass before you report back.
- Toolchain: `export PATH=$HOME/.local/share/mise/installs/flutter/latest/bin:$PATH
  ANDROID_HOME=$HOME/Android/Sdk
  JAVA_HOME=$HOME/.local/share/mise/installs/java/temurin-21.0.12+101.0.LTS`
