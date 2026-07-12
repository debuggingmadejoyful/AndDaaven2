# Davening Made Joyful — Codebase Guide

A modern Android **siddur** (Jewish prayer book) app. It's a ground-up Kotlin / Jetpack
Compose rebuild of the abandoned Java app **AndDaaven** (originally "AndSiddur") by
Sara & Shmuel Popper. This repo (`AndDaaven2`) is the rewrite; the legacy Java source
lives at `C:\repos\anddaaven` for reference only.

> **Name & package were rebranded on 2026-07-12** from *AndDaaven* to
> **Davening Made Joyful** (DMJ — matches the owner's `debuggingmadejoyful` brand).
> Package/appId is now `tech.debuggingmadejoyful.davening`. See **Branding** below.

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
./gradlew.bat assembleDebug          # build debug APK -> app/build/outputs/apk/debug/
./gradlew.bat installDebug           # build + install on a connected device/emulator
./gradlew.bat testDebugUnitTest      # JVM unit tests (only the template ExampleUnitTest exists)
./gradlew.bat connectedDebugAndroidTest   # instrumented tests (needs a device)
```
On this Windows machine use `gradlew.bat` (the Bash tool is git-bash). Gradle 8.11.1.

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
ui/components/             Shared composables (TefillaButtons)
ui/theme/                  Color.kt (brand palette), Theme.kt, Type.kt
data/tefilla/              Tefilla domain model + TefillaRepository(Impl) + TefillaType enum
data/preferences/          PreferencesRepository (DataStore)
```

### Prayer content model

Prayer texts are **bundled assets** in `app/src/main/assets/` as `*.utf8` files
(e.g. `shacharit-ashkenaz.utf8`). `TefillaRepositoryImpl` parses them:
- split the file on the **vertical-tab** char `` → **sections**
- split each section on `\n`; the first line is the section name, the rest are paragraphs
- result is a `Tefilla(name, List<TefillaSection(name, List<paragraph>)>)`

`TefillaType` (enum) is the single source of truth for which prayers exist and which asset
each maps to (`getTefillaPath`). Text is rendered **RTL / justified** in a `LazyColumn`.

**Nusach: Ashkenaz only.** Every asset is `*-ashkenaz.utf8` and the repo hardcodes them.
The legacy app supported three nusachim (Ashkenaz, Edot HaMizrach, Ari/Chabad) — multi-nusach
is heritage but **not yet ported**.

### Notable features already working
- **Pinch-to-zoom** text sizing (persisted to DataStore) — `ui/tefilla/TefillaScreen.kt`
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

- **Resource filenames must be lowercase** (`a-z0-9_`). Historic uppercase font files in
  `res/font/` (e.g. `FreeMonoSubset.ttf`) broke resource merging and were renamed to
  lowercase. NB: the bundled Hebrew fonts (Taamey David/Frank CLM, Nachlieli, SIL Ezra,
  Free*) are **not yet wired into the UI** — nothing references `R.font.*` yet.
- **Manual DI:** to add a screen, add a `*ViewModel` with a `provideFactory`, a route in
  `DaveningNavGraph`, and a destination in `DaveningNavigation`.
- **Typed navigation:** the Tefilla route uses a `@Serializable data class TefillaUri` and
  `composable<TefillaUri>` + `toRoute()`. Follow that pattern for new args.
- Version is still `1.0` / `versionCode 1` — bump before any release.

## Known gaps / good next steps

- Port **multi-nusach** (Sefard, Edot HaMizrach, Ari/Chabad) — asset set + a nusach selector.
- Wire up the **Hebrew fonts** already in `res/font/` (font picker was in the legacy app).
- Re-implement legacy settings not yet ported: nikud/meteg toggles, keep-screen-on, full-screen.
- The Preferences top-bar overflow (`MoreVert`) menu action in Tefilla is a **stub**.
- No real tests yet (only template `ExampleUnitTest` / `ExampleInstrumentedTest`).

## History

Legacy Java app: `com.saraandshmuel.anddaaven`, reached v0.3.11, custom Hebrew text engine
(`HebrewMarkTextView`, `HebrewDate`, native `calendar.cpp`), texts from OpenSiddur (CC BY-SA 3.0).
Original creator unreachable; this is an independent modernization.
