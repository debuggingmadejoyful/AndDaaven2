# Davening Made Joyful — Codebase Guide

A modern Android **siddur** (Jewish prayer book) app. It's a ground-up Kotlin / Jetpack
Compose rebuild of the abandoned Java app **AndDaaven** (originally "AndSiddur") by
Sara & Shmuel Popper. This repo (`AndDaaven2`) is the rewrite; the legacy Java source
is not checked out on this Linux machine (it was at `C:\repos\anddaaven` on the old Windows box).

> **Name & package were rebranded on 2026-07-12** from *AndDaaven* to
> **Davening Made Joyful** (DMJ — matches the owner's `debuggingmadejoyful` brand).
> Package/appId is now `tech.debuggingmadejoyful.davening`. See **Branding** below.

> **Flutter rewrite in progress (started 2026-11-11, branch `flutter-rewrite`).** The app is
> being rebuilt in Flutter under `flutter_app/` for Android + iOS; the Kotlin app described
> below is now the reference implementation only. Contract, content schema and deliberate
> behaviour changes are in `flutter_app/docs/REWRITE_PLAN.md`. Texts are bundled JSON under
> `flutter_app/assets/texts/` (hand-edited from now on; `tool/import_texts/` produced them
> and `validate.py` checks them). Build: `cd flutter_app && flutter build apk --debug`,
> tests: `flutter test`. Flutter comes from mise.

## Tech stack

- **Kotlin 2.0**, **Jetpack Compose** (Material 3, Compose BOM), Navigation-Compose (typed routes)
- `compileSdk 36`, `minSdk 33`, `targetSdk 34`, JVM 17
- Gradle Kotlin DSL (`build.gradle.kts`) + version catalog (`gradle/libs.versions.toml`)
- **DataStore (Preferences)** for settings, **kotlinx.serialization** for typed nav args
- Glance dependencies are present (app-widget) but no widget is implemented yet
- **No DI framework** — ViewModels are built by hand via `provideFactory(...)` companions
- **No README**; this file is the entry point.

## Build & run

```bash
./gradlew assembleDebug              # build debug APK -> app/build/outputs/apk/debug/
./gradlew installDebug               # build + install on a connected device/emulator
./gradlew testDebugUnitTest          # JVM unit tests (TefillaParserTest + template ExampleUnitTest)
./gradlew connectedDebugAndroidTest   # instrumented tests (needs a device)
```
Development moved from Windows to Linux (Omarchy) in 2026-11. Gradle 8.11.1 needs JDK 21 (mise temurin-21; Android
Studio's JBR is 25 and too new), set as `JAVA_HOME` in `~/.bashrc`; the SDK is at `~/Android/Sdk` (`local.properties`, untracked),
with `platform-tools` on `PATH` via `~/.bashrc`. `.gitattributes` keeps everything LF in the repo
(`*.bat` checks out CRLF) — don't let a Windows checkout re-commit CRLF.

## Architecture (MVVM + single-Activity Compose)

`MainActivity` → `DaveningApp` → `DaveningNavGraph` (a `NavHost`). Repositories are created
once in `DaveningApplication` and threaded down; each screen has a `ViewModel` built by a
`provideFactory` companion.

Package root: `app/src/main/java/tech/debuggingmadejoyful/davening/`

```
DaveningApplication.kt     App class; constructs the repositories (manual DI root)
MainActivity.kt            (ui/) single Activity; sets Compose content
ui/DaveningApp.kt          Scaffold + ModalNavigationDrawer + top-level state
DaveningNavGraph.kt        NavHost: Home, Tefilla (typed TefillaUri route), Preferences
DaveningNavigation.kt      DaveningDestinations (route constants) + NavigationActions
ui/AppDrawer.kt            Navigation drawer + the branded logo header
ui/home/                   HomeRoute + HomeViewModel
ui/tefilla/                TefillaRoute/Screen + ViewModel + Component composables
ui/preferences/            PreferencesRoute/Screen + ViewModel
ui/zmanim/                 ZmanimRoute/Screen + ViewModel (Hebrew date, parasha, zmanim table)
ui/components/             Shared composables (TefillaButtons, TextSourceOnboardingDialog)
ui/theme/                  Color.kt (brand palette), Theme.kt, Type.kt
data/tefilla/              Tefilla domain model + TefillaRepository(Impl) + TefillaType enum
                           + TextSourceTefillaRepository (routes built-in vs Sefaria)
data/preferences/          PreferencesRepository (DataStore) + TextSource enum
data/sefaria/              Sefaria API client + download-and-cache repository (see below)
data/calendar/             Zmanim + Hebrew calendar foundation (see below): JewishDateProvider
                           (the sunset-rolled "liturgical today"), LocationRepository, CityPreset
data/liturgy/              Day-dependent liturgy (see below): LiturgyEngine (rules over
                           KosherJava TefilaRules), SefariaConditionTagger, overrides model
```

### Prayer content model

Prayer texts are **bundled assets** in `app/src/main/assets/` as `*.utf8` files
(e.g. `shacharit-ashkenaz.utf8`). `TefillaRepositoryImpl.parseSections` parses them:
- split the file on the **vertical-tab** char `` → **sections**
- split each section on `\n`; the first line is the section name, the rest are paragraphs
- a separator followed by a **blank line** continues the previous section (no new name)
- assets are stored LF but may arrive CRLF from a Windows checkout, so every line is trimmed —
  regression-tested in `app/src/test/.../TefillaParserTest.kt`, which parses all bundled assets
- result is a `Tefilla(name, List<TefillaSection(name, List<paragraph>)>)`; loading is a
  `suspend` call on `Dispatchers.IO` returning `Result.Success`/`Result.Error`

`TefillaType` (enum) is the single source of truth for which prayers exist and which asset
each maps to (`getTefillaPath`). All 8 types (incl. Kiddush Levana, fast-day Mincha, Chanuka,
Esther) are listed in the nav drawer — except fast-day Mincha, which is offered only when
the built-in text source is selected (Sefaria lacks it; regular Mincha carries the fast-day
insertions via liturgy conditions). Text is rendered **RTL / justified** in a `LazyColumn`
(positional item keys — section names such as Kaddish can repeat, so they must not be keys).

**Nusach: built-in assets are Ashkenaz only** (`*-ashkenaz.utf8`, hardcoded). **Multi-nusach
is available via the Sefaria source**: a `Nusach` enum (Ashkenaz / Sefard / Edot HaMizrach)
maps to Sefaria's three siddurim. Each siddur has a *different* index tree, so
`SefariaTefillaRepository.sefariaRefs(type, nusach)` keeps a per-nusach table of node refs
(a tefilla can span several nodes, e.g. Sefard Shacharit = "Upon Arising" + "Weekday
Shacharit"). Non-Ashkenaz nusachim have no built-in counterpart — unmapped tefillot fall
back to the built-in Ashkenaz text.

### Sefaria text source (`data/sefaria/`)

Besides the bundled assets, tefillot can be served from the **Sefaria library**
(free API, no key — https://developers.sefaria.org), chosen on a **first-launch dialog**
(`TextSourceOnboardingDialog`, gated by the `onboarding_done` preference) or in Preferences.
Strategy is **download-and-cache**: texts are fetched once into
`filesDir/sefaria/<TefillaType>.json` and everything afterwards is offline.

- `SefariaApi` — thin `HttpURLConnection` client; v2 index (node tree), versions list, and
  v3 texts (`version=source` + optional translation selector, `return_format=strip_only_footnotes`).
  Parsing lives in pure companion functions, unit-tested in `SefariaApiParsingTest`.
- `SefariaTefillaRepository` — maps a `TefillaType` to a Sefaria ref (`sefariaRef`; null for
  Kiddush Levana / fast-day Mincha / Esther, which Sefaria lacks), walks the index tree,
  fetches all leaf nodes (4-way concurrency, per-type mutex against duplicate downloads),
  and caches. Cache is keyed to the translation selector — changing translation re-downloads.
  Section names use the leaf `heTitle`.
- `TextSourceTefillaRepository` — the `TefillaRepository` the app actually uses; routes by the
  `TextSource` preference and **falls back to bundled assets on any Sefaria failure**
  (offline with no cache, unmapped tefilla), so the user always gets text.
- Translation selectors: `""` = Hebrew only, `"translation"` = Sefaria's default (English
  Metsudah), or `"<languageFamilyName>|<versionTitle>"` for a specific version. The
  Preferences picker lists only versions with **redistributable licenses** (Public Domain /
  CC0 / CC-BY(-SA) — `SefariaApi.isPermissiveLicense`); "Powered by Sefaria" attribution is
  shown in Preferences.
- Sefaria segments carry inline HTML (`<b>`, `<small>` instructions) — rendered via
  `AnnotatedString.fromHtml` when `TefillaSectionParagraph.isHtml` is true. Translations
  render at 0.75× the text size in one of three layouts (`TranslationLayout` preference:
  below the Hebrew, or side-by-side with Hebrew right/left) and can be toggled on/off from
  the tefilla top-bar overflow menu (shown only when the tefilla has any translation) or a
  Preferences switch — both write the same `show_translation` preference.
- **Downloads block the UI**: `SefariaTefillaRepository.progress` is a
  `StateFlow<SefariaDownloadProgress?>`; while non-null, `DaveningApp` shows the modal
  `SefariaDownloadDialog` (tefilla x of y, sections done/total). Cache is keyed to
  nusach + translation selector — changing either re-downloads all mapped tefillot.
- **Source footer**: `Tefilla.sourceDescription` ("Built-in text · Nusach Ashkenaz" or
  "Sefaria · Nusach X · <version titles>") renders as a small footer item at the end of
  the tefilla LazyColumn.
- `DaveningApplication.applyTextSettings(TextSettings)` persists source/translation/nusach
  and prefetches all mapped tefillot on an application-scope coroutine.

### Zmanim & the liturgical day (`data/calendar/`, Session 1 of ROADMAP.md)

Built on **KosherJava zmanim 2.5.0** (`com.kosherjava:zmanim`, LGPL 2.1 — plain Gradle
dependency, attribution shown in Preferences → Location & calendar).

- `JewishDateProvider` is the **single source of truth for "today" in halachic terms**:
  the Hebrew date **rolls at sunset**, not midnight (Maariv after shkia belongs to the
  next Hebrew day). Day-dependent logic must consult it — never `LocalDate.now()`.
  `JewishDateProvider.today` is a `Flow<LiturgicalDay>` that re-emits when the location
  or Israel-mode preference changes and again at each rollover (it sleeps until the next
  sunset). The pure logic is in companion functions (`liturgicalDate`, `liturgicalDay`,
  `resolveInIsrael`) so it unit-tests without Android — see `JewishDateProviderTest`.
- **Rollover fallback**: with no location at all, the date rolls at a fixed **18:00 local**
  (documented roadmap decision); the Zmanim screen shows a warning card pointing to the
  location options in Preferences.
- `LocationRepository.location` resolves, in order: manual `CityPreset` (51 offline preset
  cities, Preferences → Location) → last-known coarse device location (permission is
  requested from the Zmanim screen, never blocking anything) → null. Zmanim/rollover use
  the **location's own timezone**, so a manual city far from the device rolls at that
  city's sunset.
- **Israel/diaspora** (`IsraelMode` pref): AUTO detects via a two-box lat/lon approximation
  of Israel (`LocationRepository.isInIsrael`; Golan included, Amman excluded; no location →
  diaspora); ISRAEL/DIASPORA pin it. Wired into `JewishCalendar.setInIsrael`, which Session 2's
  liturgy rules will rely on.
- The **Zmanim screen** (`ui/zmanim/`) shows the liturgical Hebrew date, upcoming parasha,
  and a zmanim table (alos 16.1°, misheyakir 11.5°, sunrise, shema MGA/GRA, tefilla GRA,
  chatzos, mincha gedola/ketana, plag, shkia, tzeis 8.5°, tzeis 72) computed with
  `ComplexZmanimCalendar` for the civil day at the selected location. The Hebrew date also
  appears in the drawer header and on Home (passed down from `DaveningApp`, which collects
  `jewishDateProvider.today`).
- KosherJava gotchas: `ZmanimCalendar` takes `java.util.Calendar` (no java.time setters) —
  use `GregorianCalendar.from(date.atStartOfDay(zone))`; zmanim getters return nullable
  `Date` (null at extreme latitudes); `JewishCalendar(LocalDate)` exists; the Parsha enum
  is the nested `JewishCalendar.Parsha`.

### Day-dependent liturgy (`data/liturgy/`, Session 2 of ROADMAP.md)

Automatically highlights/dims calendar-dependent insertions (Ya'aleh V'Yavo, Al HaNissim,
Mashiv HaRuach / V'Ten Tal U'Matar, Tachanun, Hallel, Omer …) per the liturgical day.

- **Content model:** `TefillaCondition` (19-value enum in `data/tefilla/`) tags a
  `TefillaSection` and/or `TefillaSectionParagraph` (`condition` field; a paragraph's own
  condition wins over its section's). **Built-in assets** carry explicit markers: a
  paragraph line starting `{{YAALEH_VEYAVO}}…`, or `{{TACHANUN}}` right after the
  vertical-tab on a section-name line. `TefillaRepositoryImpl.parseSections` strips the
  marker (unknown names are stripped without tagging — forward compatible). When editing
  assets, an insertion must be its *own* line — the model is paragraph-granular (that is
  why Mashiv HaRuach and the V'Ten Bracha / Tal-U'Matar alternatives were split out of
  their blessing lines).
- **Sefaria texts** are tagged at load time (never cached) by `SefariaConditionTagger` —
  heuristics over HTML/nikud-stripped section titles and paragraph *openings*; a blessing
  merely containing a phrase inline is deliberately left untagged (a wrong dim is worse
  than no tag).
- **Rules:** `LiturgyEngine.evaluate(type, day/date, inIsrael, settings)` — pure Kotlin
  over KosherJava's `TefilaRules` (which already ships isYaalehVeyavoRecited,
  isAlHanissimRecited, tachanun shacharis/mincha, rain + hallel predicates). Notable
  semantics: Tachanun is per-service (Mincha looks ahead to tomorrow — erev Rosh Chodesh
  etc.; Maariv never says it); `isMashivHaruachRecited` excludes both transition days
  (22 Tishrei / 15 Nissan) — fine here since those are Yamim Tovim and DMJ ships weekday
  services only; rain texts are `recentlySwitched` for 30 days after each switch (walks
  back over the start/end-date predicates) and render **bold**. The engine consumes the
  sunset-rolled `LiturgicalDay` — never `LocalDate.now()`.
- **Rendering** (highlight/dim, not hide): said-today paragraphs get a tinted background +
  "✓ <name> — said today" chip; not-said get 0.45 alpha + a "not said today" chip
  (`ConditionDecoration` in `TefillaParagraphComponent`, resolved per paragraph in
  `TefillaSectionComponent`). A whole *section* that is not said today (Tachanun, Hallel,
  Musaf…) collapses to its dimmed header + chip with a chevron; tapping the header
  expands/collapses (`rememberSaveable`, resets when the day makes it applicable again). An OMER-tagged section shows a "Today is day N of the Omer"
  banner computed from KosherJava (works for every source/nusach). `TefillaViewModel`
  combines `jewishDateProvider.today` + `preferencesRepository.liturgySettings` into
  `uiState.ruling`, so the open tefilla re-rules at sunset rollover without reloading text.
- **Overrides** (Preferences → Advanced, decision #3): master `smart_insertions` switch
  (off → ruling null → plain rendering), `rain_override` (auto/force-winter/force-summer,
  drives both rain pairs), per-condition Auto/Always/Never (`condition_overrides`, encoded
  `NAME=SHOW;NAME2=HIDE` in DataStore). The Israel/diaspora pin stays under Location &
  calendar. Tests: `LiturgyEngineTest` (18), `SefariaConditionTaggerTest` (6), plus
  marker + asset-regression tests in `TefillaParserTest`.

### Notable features already working
- **Pinch-to-zoom** text sizing — `ui/tefilla/TefillaScreen.kt`; clamped to 8–72sp and
  persisted to DataStore once per gesture (on gesture end), not per frame
- **Scroll-to-section**: an end-side drawer lists sections and `animateScrollToItem`s to them
- Light / dark / follow-system theme + adjustable text size (Preferences screen)

## Branding

- **Display name:** `app_name` = "Davening Made Joyful" (`res/values/strings.xml`).
  Intended Play Store title: **"Davening Made Joyful – Siddur"** (store-side, not in code).
- **Palette — tekhelet + gold** (retires the stock Compose purple). Defined as tokens in
  `ui/theme/Color.kt`; full light/dark Material 3 schemes in `Theme.kt`.
  - `Tekhelet #1C5F80` (the tzitzis-thread blue) = primary, `Gold #E3B24C` = secondary,
    `Parchment #F3EAD6` = grounds.
  - `DaveningTheme` defaults **`dynamicColor = false`** on purpose, so the brand palette
    shows instead of the device's wallpaper (Material You) colors. Don't flip this back on
    without intent.
- **Logo — "The Atara" (open siddur held in a tallis):** built as **vector drawables**
  (no PNGs; minSdk 33 means adaptive icons everywhere).
  - Launcher: `res/mipmap-anydpi/ic_launcher.xml` + `ic_launcher_round.xml` →
    `drawable/ic_launcher_background.xml` (parchment + tekhelet stripes),
    `ic_launcher_foreground.xml` (the book), `ic_launcher_monochrome.xml` (themed-icon layer).
  - In-app: `drawable/ic_logo.xml` (light) / `ic_logo_night.xml` (dark, gold-on-tekhelet) —
    shown full-colour in the drawer header via `Image` (theme-selected in `AppDrawer.kt`).
  - `drawable/ic_book_glyph.xml` — a small tintable book for the top-bar menu buttons.

## Conventions & gotchas

- **Two device-only crash classes JVM unit tests can't catch** (both bit us on 2026-07-12):
  (1) Android's ICU regex is stricter than the JVM's — always escape closing braces
  (`\{\{…\}\}`); an unescaped `}}` passes `testDebugUnitTest` but throws
  `PatternSyntaxException` on device. (2) Never `continue`/`break` past composable calls
  inside a loop in a `@Composable` — it compiles but crashes at runtime with a Compose
  "Start/end imbalance"; wrap the call in an `if` instead. After touching regexes or
  composable control flow, do a quick `installDebug` + launch.
- **Resource filenames must be lowercase** (`a-z0-9_`). Historic uppercase font files in
  `res/font/` (e.g. `FreeMonoSubset.ttf`) broke resource merging and were renamed to
  lowercase. NB: the bundled Hebrew fonts (Taamey David/Frank CLM, Nachlieli, SIL Ezra,
  Free*) are **not yet wired into the UI** — nothing references `R.font.*` yet.
- **Manual DI:** to add a screen, add a `*ViewModel` with a `provideFactory`, a route in
  `DaveningNavGraph`, and a destination in `DaveningNavigation`.
- **Typed navigation:** the Tefilla route uses a `@Serializable data class TefillaUri` and
  `composable<TefillaUri>` + `toRoute()`. Follow that pattern for new args. Route checks use
  `hasRoute<TefillaUri>()` (never string-match the serialized route). All drawer navigation
  goes through `DaveningNavigationActions`, which applies `popUpTo(start)` + `launchSingleTop`
  + state save/restore so the back stack never grows. **Exception:** `navigateToTefilla` must
  NOT use `restoreState` — all tefillot share the `TefillaUri` destination, so restoring its
  saved state resurrects the previous tefilla's arguments and tefilla→tefilla navigation
  silently no-ops (this was a real bug, fixed 2026-07-12).
- **The drawer's tefilla list** comes from three **index-aligned** string arrays in
  `strings.xml` (`TefillaNameEnglish` / `TefillaNameHebrew` / `TefillaNameEnum`) — adding a
  tefilla means updating all three in the same position, plus `TefillaType` and the
  `getTefillaPath`/`getTefillaName` mappings.
- Version is still `1.0` / `versionCode 1` — bump before any release.

## Known gaps / good next steps

- Port **multi-nusach** (Sefard, Edot HaMizrach, Ari/Chabad) — asset set + a nusach selector.
- Wire up the **Hebrew fonts** already in `res/font/` (font picker was in the legacy app).
- Re-implement legacy settings not yet ported: nikud/meteg toggles, keep-screen-on, full-screen.
- Translation coverage on Sefaria is per-node: some tefillot/nodes have no translation even
  when one is selected (e.g. Sefard Chanukah) — the overflow toggle hides itself there.
  Non-permissive-license versions (Artscroll, Koren, most non-English) are deliberately
  filtered out of the translation picker; a "show unverified licenses" toggle could be added.
- Only unit test so far is `TefillaParserTest` (parser + bundled-asset regression);
  no UI/instrumented tests yet.
- Enable `isMinifyEnabled` for release (needs R8 rules vetted for kotlinx-serialization).

## History

Legacy Java app: `com.saraandshmuel.anddaaven`, reached v0.3.11, custom Hebrew text engine
(`HebrewMarkTextView`, `HebrewDate`, native `calendar.cpp`), texts from OpenSiddur (CC BY-SA 3.0).
Original creator unreachable; this is an independent modernization.
