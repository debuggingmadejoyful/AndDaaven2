Read `/home/dovi/repos/mobile-playbook/README.md` first for account, signing, release, and store conventions.

# Ner Tefilla - Repository Guide

`Ner Tefilla - Siddur` (`tech.debuggingmadejoyful.nertefilla`) is a free, offline siddur for Android and iOS. The active codebase is the Flutter app under `flutter_app/`. The original Kotlin app under `app/` and root `CLAUDE.md` remain as reference notes only and can be retired once no longer needed (at which point `CLAUDE.md` should be replaced with `@AGENTS.md`).

## Directory layout

- `flutter_app/`: Primary Flutter application (Android and iOS).
- `flutter_app/lib/data/calendar/`: Clean-room Hebrew calendar (`JewishDate`, `JewishCalendar`), zmanim engine (`ComplexZmanimCalendar`, `ZmanimCalculator`), `JewishDateProvider` (sunset-rolled liturgical day), 51 offline `CityPreset` entries, and optional coarse device location via `LocationRepository`.
- `flutter_app/lib/data/liturgy/`: Liturgical rules (`LiturgyRules`, `LiturgyEngine`, `VisibleTefilla`) hiding unsaid conditional paragraphs/sections, bolding recently switched rain texts, and computing the Omer day banner.
- `flutter_app/lib/data/tefilla/`: Bundled JSON asset loader (`TefillaRepository`), `Nusach` (`ashkenaz`, `sefard`, `edot_hamizrach`), and `TefillaType` (`SHACHARIT`, `MINCHA`, `MAARIV`, `BERACHOT`, `KIDDUSH_LEVANA`, `CHANUKKA`, `ESTHER`).
- `flutter_app/lib/data/preferences/`: `shared_preferences`-backed user settings and Riverpod providers.
- `flutter_app/lib/data/analytics/`: Optional Firebase Core, Analytics, and Crashlytics wrapper gated by `analyticsEnabled` (*Help improve Ner Tefilla* in Preferences).
- `flutter_app/lib/ui/`: Home, tefilla reader (pinch-to-zoom, section-jump drawer, long-press instruction reveal), zmanim, preferences, attribution/licences screen, and tekhelet/gold/parchment Material 3 theme.
- `flutter_app/assets/texts/`: Bundled JSON liturgical texts (`index.json`, `ashkenaz/`, `sefard/`, `edot_hamizrach/`, `common/`, and `ATTRIBUTION.md`). Hand-edited JSON is the source of truth, with no runtime Sefaria network calls.
- `flutter_app/tool/import_texts/validate.py`: Schema, markup, encoding, and index validator for `flutter_app/assets/texts/`.
- `site/`: Static website and support pages for `https://nertefilla.debuggingmadejoyful.tech` (landing page, `/privacy/`, and `/licenses/` with bundled GPL v2 font source archives under `site/licenses/sources/`).
- `docs/store-listing/`: Google Play and Apple App Store copy, data safety tables, icons, and feature graphic.

## Commands

Run Flutter commands inside `flutter_app/`:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter build appbundle --release
```

Validate bundled JSON texts inside `flutter_app/`:

```bash
python3 tool/import_texts/validate.py
```

Key parity and unit tests live under `flutter_app/test/data/` (including `kosherjava_parity_test.dart` against `test/fixtures/kosherjava_*.txt*`, `liturgy_engine_test.dart`, `zmanim_calculator_test.dart`, and `jewish_date_provider_test.dart`) and widget tests under `flutter_app/test/ui/`.

## Conventions

- Never write comments in code. Names and structure carry the meaning.
- Do not commit without explicit direction.
- `flutter_app/android/app/build.gradle.kts` applies Google Services and Crashlytics only when `android/app/google-services.json` exists, and reads `NERTEFILLA_UPLOAD_*` upload keystore properties from Gradle properties.
- `.github/workflows/ios-release.yml` handles manual iOS builds and optional TestFlight uploads on `macos-latest`.
