# Ner Tefilla - Siddur

A free, offline Hebrew siddur and zmanim app for Android and iOS. The active Flutter application lives in `flutter_app/`. The original Kotlin and Jetpack Compose prototype remains in `app/` as reference.

- Website: https://nertefilla.debuggingmadejoyful.tech
- Privacy policy: https://nertefilla.debuggingmadejoyful.tech/privacy/
- Licences and font source archives: https://nertefilla.debuggingmadejoyful.tech/licenses/

## Where it comes from

The original Kotlin app in `app/` started as a rebuild of AndDaaven by S. Popper, which was last updated in 2013:

- Google Code archive: https://code.google.com/archive/p/anddaaven
- GitHub export of that archive: https://github.com/shmuelp/anddaaven
- The copy this work started from: https://github.com/debuggingmadejoyful/anddaaven

The Flutter app in `flutter_app/` uses clean-room Hebrew calendar and zmanim code verified against KosherJava fixtures, verified Public Domain / CC0 / CC-BY prayer texts (see `flutter_app/assets/texts/ATTRIBUTION.md`), and four bundled Culmus/Taamey Hebrew fonts.

## Licence

AndDaaven was published under the GNU General Public License, version 2. This repository is released under the same licence. See `LICENSE`.

Bundled texts and fonts keep their own terms, documented in `flutter_app/assets/texts/ATTRIBUTION.md` and `site/licenses/index.html`.
