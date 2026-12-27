# Ner Tefilla

Flutter siddur application (`tech.debuggingmadejoyful.nertefilla`) supporting Ashkenaz, Sefard, and Edot HaMizrach nusachot with local zmanim and Hebrew calendar awareness.

## Architecture

- `lib/main.dart` and `lib/app.dart`: initializes timezones, preferences, and optional Firebase telemetry, then mounts `DaveningApp` inside a `ProviderScope`.
- `lib/data/tefilla/`: loads JSON liturgy assets from `assets/texts/` (`ashkenaz`, `sefard`, `edot_hamizrach`, `common`) and evaluates conditional sections.
- `lib/data/calendar/`: Hebrew calendar computation, city presets, device location lookup, and zmanim calculation.
- `lib/data/liturgy/`: liturgical rules engine determining visible tefillot and daily additions.
- `lib/data/preferences/`: `shared_preferences`-backed user settings and Riverpod state.
- `lib/data/analytics/`: Firebase Core, Analytics, and Crashlytics wrapper.
- `lib/ui/`: home, tefilla reader (with pinch-to-zoom and section drawer), zmanim, preferences, attribution, and light/dark theming.

## Development and Testing

```bash
flutter pub get
flutter analyze
flutter test
```

## Android Build and Signing

```bash
flutter build apk --debug
flutter build appbundle --release
```

`android/app/build.gradle.kts` applies `com.google.gms.google-services` and `com.google.firebase.crashlytics` only when `android/app/google-services.json` is present.

Release builds read `NERTEFILLA_UPLOAD_STORE_FILE`, `NERTEFILLA_UPLOAD_STORE_PASSWORD`, `NERTEFILLA_UPLOAD_KEY_ALIAS`, and `NERTEFILLA_UPLOAD_KEY_PASSWORD` from Gradle properties (for example `~/.gradle/gradle.properties`), falling back to debug signing when `NERTEFILLA_UPLOAD_STORE_FILE` is unset.

## iOS Build and CI

`.github/workflows/ios-release.yml` runs on `macos-latest` via `workflow_dispatch`:

- Runs `flutter pub get` and `flutter test`.
- Decodes `IOS_GOOGLE_SERVICE_INFO_PLIST_B64` into `ios/Runner/GoogleService-Info.plist` when set.
- Imports `APPLE_P12_B64`, `APPLE_P12_PASSWORD`, and `APPLE_PROVISIONING_PROFILE_B64` into a temporary keychain when set; otherwise builds with `--no-codesign`.
- Uploads the `.ipa` (or `.xcarchive` for unsigned runs) as a workflow artifact, and optionally uploads to TestFlight when `upload_to_testflight` is enabled and `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_KEY_P8_B64` are configured.
