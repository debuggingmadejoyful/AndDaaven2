# Ner Tefilla

Flutter siddur application (`tech.debuggingmadejoyful.nertefilla`) supporting Ashkenaz, Sefard, and Edot HaMizrach nusachot with local zmanim and Hebrew calendar awareness.

## Architecture

- `lib/main.dart` and `lib/app.dart`: initializes timezones, settings, and optional Firebase telemetry, then mounts `DaveningApp` inside a `ProviderScope`.
- `lib/data/tefilla/`: loads bundled JSON prayer texts from `assets/texts/` (`ashkenaz`, `sefard`, `edot_hamizrach`, `common`) and provides nusach-aware labels (`davening` for Ashkenaz/Sefard, `tefilla` for Edot HaMizrach).
- `lib/data/calendar/`: clean-room Hebrew calendar (`JewishDate`, `JewishCalendar`), 51 city presets, optional coarse device location lookup, and 14-entry zmanim engine (`KosherZmanim`, `ZmanimCalculator`).
- `lib/data/liturgy/`: daily rules engine (`LiturgyEngine`, `VisibleTefilla`, `liturgy_summary.dart`) determining visible prayers, seasonal insertions, and home screen badges.
- `lib/data/preferences/`: `shared_preferences`-backed user settings (`AppPreferences`, `PreferencesRepository`) and Riverpod state (`lib/data/providers.dart`).
- `lib/data/changelog/`: offline versioned changelog powering the update popup and `What's new` screen in Settings.
- `lib/data/analytics/`: optional Firebase Core, Analytics, and Crashlytics wrapper.
- `lib/ui/`: home (with customizable quick zmanim card), tefilla reader (pinch-to-zoom, section drawer, optional English instructions, Today's davening/tefilla sheet), zmanim, card-grouped Settings, dedicated `DaveningOverridesScreen`, `WhatsNewDialog` / `ChangelogScreen`, `AttributionScreen`, and light/dark theming.

## Development and Testing

```bash
flutter pub get
flutter analyze
flutter test
python3 tool/import_texts/validate.py
```

## Android Build and Signing

```bash
flutter build apk --debug
flutter build appbundle --release
```

`android/app/build.gradle.kts` applies `com.google.gms.google-services` and `com.google.firebase.crashlytics` only when `android/app/google-services.json` is present (kept untracked locally because the repository is public).

Release builds read `NERTEFILLA_UPLOAD_STORE_FILE`, `NERTEFILLA_UPLOAD_STORE_PASSWORD`, `NERTEFILLA_UPLOAD_KEY_ALIAS`, and `NERTEFILLA_UPLOAD_KEY_PASSWORD` from Gradle properties (for example `~/.gradle/gradle.properties`), falling back to debug signing when `NERTEFILLA_UPLOAD_STORE_FILE` is unset.

## iOS Build and CI

`.github/workflows/ios-release.yml` runs on `macos-latest` via `workflow_dispatch`:

- Runs `flutter pub get` and `flutter test`.
- Decodes `IOS_GOOGLE_SERVICE_INFO_PLIST_B64` into `ios/Runner/GoogleService-Info.plist` when set (bundled conditionally by an Xcode Run Script phase).
- Imports `APPLE_P12_B64`, `APPLE_P12_PASSWORD`, and `APPLE_PROVISIONING_PROFILE_B64` into a temporary keychain when set, or falls back to `--no-codesign`.
- Uploads the `.ipa` (or `.xcarchive` for unsigned runs) as a workflow artifact, and optionally uploads to TestFlight when `upload_to_testflight` is enabled and `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_KEY_P8_B64` are configured.
