# Davening Made Joyful — Feature Roadmap

Handoff plan for future Claude Code sessions. **Each session implements one numbered
feature below, in order** (order = dependency order + market priority from the July 2026
competitive research). Before starting a session, read `CLAUDE.md` first; it describes the
architecture this roadmap assumes. After finishing a feature, update its checkbox and the
"Status" line, and record any deviations in the feature's section.

## Where this came from

Deep market research (2026-07-12) across ArtScroll Smart Siddur, RustyBrick, Chabad's
Siddur Torah Ohr / Annotated apps, Tfilon, SiddurApp, Kol Yaakob, and Sefaria found:

- **Automatic day-dependent liturgy logic** (Ya'aleh V'Yavo, Al HaNissim, Mashiv
  HaRuach/V'Ten Tal, Hallel, Tachanun, Sefirat HaOmer) is the *universal* table-stakes
  feature of the category — every competitor has it. It is DMJ's largest gap.
- **Bundled zmanim + Hebrew calendar** is the second universal expectation (validates the
  existing plan). Prayer-time notifications are a common fast-follow.
- DMJ's **free license-filtered English translations** are a genuine differentiator
  (RustyBrick charges $8.99+ for translation; ArtScroll/Koren are paid apps).
- Cheap differentiators: Mizrach compass, luach/iCal export. **Skip** minyan finder
  (needs an externally maintained database).
- Inline halachic commentary has **no verified open-license dataset** — the realistic
  path is hand-authored instructions (what SiddurApp/Tfilon appear to do).

## Product decisions already made (owner-confirmed 2026-07-12)

These are settled — do not re-ask:

1. **Israel vs. diaspora IS handled** — it affects V'Ten Tal dates, Yom Tov Sheni, and
   Ya'aleh V'Yavo days. Auto-detect from location when available, with an explicit
   preference override.
2. **Sunset date rollover IS required** — Maariv after shkia belongs to the *next*
   Hebrew day. All day-logic must consult a single shared "liturgical today" provider,
   never `LocalDate.now()` directly.
3. **Users can override everything** the automatic logic decides, via an **"Advanced"
   section in Preferences** (e.g. force-show Ya'aleh V'Yavo, pin Israel/diaspora mode,
   force tal/geshem state). Keep the main Preferences screen simple.
4. **Nusach Ari (Chabad) is in scope** via Sefaria's "Weekday Siddur Chabad"
   (Hebrew-only is acceptable; there is no translation).

---

## Session 1 — Zmanim engine + Hebrew calendar foundation

**Status: done (2026-07-12)**

The foundation everything else builds on. Add the calendar/zmanim engine and the shared
"liturgical today" concept; expose a basic zmanim + Hebrew date screen.

- [x] Add `com.kosherjava:zmanim` (Maven Central, LGPL 2.1) to the version catalog.
      It provides BOTH zmanim and the `JewishCalendar`/`JewishDate` predicates
      (`isRoshChodesh()`, `isChanukah()`, omer day, tal/geshem season) needed by Session 2.
      Alternative if KMP matters later: `KosherKotlin` (Sternbach-Software). LGPL 2.1
      compliance = keep it a normal Gradle dependency + add attribution in Preferences.
      *Done: version 2.5.0; attribution in Preferences → Location & calendar.*
- [x] `data/calendar/JewishDateProvider` (or similar): single source of truth for
      "today" in halachic terms. **Must roll the Hebrew date at sunset** (decision #2),
      using location-based sunset when available, with a documented fallback (e.g. fixed
      18:00 local or civil-date + warning) when location is unavailable.
      *Done: `JewishDateProvider.today` (Flow<LiturgicalDay>) re-emits at each sunset and
      on location/mode changes; fallback = fixed 18:00 local, with a warning card on the
      Zmanim screen. Pure logic lives in companion functions for testability.*
- [x] Location: coarse location permission, last-known-location strategy, manual city
      fallback in Preferences (Tfilon computes fully offline for 120 preset cities —
      offline-first is the bar). Never block prayer text on location.
      *Done: `data/calendar/LocationRepository` + 51-city `CityPreset` table; permission
      requested from the Zmanim screen, never blocking anything.*
- [x] Israel/diaspora mode (decision #1): auto from location, override pref. Wire into
      `JewishCalendar.inIsrael`.
      *Done: `IsraelMode` AUTO/ISRAEL/DIASPORA pref; AUTO uses a two-box lat/lon
      approximation of Israel (Golan covered, Amman excluded); AUTO with no location
      defaults to diaspora.*
- [x] Zmanim screen: today's Hebrew date, parasha, main zmanim (alos, latest shema/tefilla,
      chatzos, mincha gedola/ketana, shkia, tzeis). New nav destination via the existing
      manual-DI pattern (ViewModel + `provideFactory`, route in `DaveningNavGraph`,
      destination in `DaveningNavigation`, drawer entry in `AppDrawer`).
      *Done: also shows misheyakir (11.5°), sunrise, latest shema MGA, plag, tzeis 72;
      zmanim are for the civil day at the selected location, in that location's timezone.*
- [x] Show today's Hebrew date in the Home screen / drawer header.
      *Done: both — drawer header under the logo, and Hebrew date + parasha on Home.*
- [x] Unit tests for the rollover logic (before/after sunset, around midnight) and
      Israel/diaspora switching.
      *Done: `JewishDateProviderTest` (12 tests) — sunset boundary, midnight no-double-advance,
      18:00-fallback boundary, per-city rollover at the same instant, winter-sunset-vs-fallback,
      Israel-mode resolution, bounding box, end-to-end formatting.*

## Session 2 — Day-dependent liturgy logic (THE flagship gap)

**Status: done (2026-07-12)** · Depends on Session 1.

Automatically surface/suppress calendar-dependent insertions so the user never needs to
know what today requires. This is the single feature that separates a "text reader" from
a "siddur app" in this market.

- [x] Content model: add conditional markers to the section/paragraph model
      (`Tefilla`/`TefillaSection`/`TefillaSectionParagraph`). Suggested: an optional
      `condition` tag per paragraph/section (e.g. `YAALEH_VEYAVO`, `AL_HANISSIM_CHANUKA`,
      `MASHIV_HARUACH`, `VTEN_TAL_UMATAR`, `TACHANUN`, `OMER`). Built-in assets need a
      marker syntax in the `.utf8` format (extend the parser + `TefillaParserTest`);
      Sefaria texts need heuristic tagging by node/section title.
      *Done: `TefillaCondition` enum (19 conditions — the suggested six plus
      AL_HANISSIM/-PURIM, MORID_HATAL, VTEN_BRACHA, VEHU_RACHUM, AVINU_MALKENU,
      ASERET_YEMEI_TESHUVA, FAST_DAY, HALLEL, ROSH_CHODESH, CHOL_HAMOED, SUKKOT,
      LEDAVID); `condition` field on both section and paragraph (paragraph wins).
      Marker syntax: a leading `{{NAME}}` on a paragraph line, or right after the
      vertical-tab on a section-name line; unknown names are stripped harmlessly.
      The assets already contained every insertion as its own instruction-prefixed
      paragraph — 83 markers were added, plus two line splits: Mashiv HaRuach out of
      the Gevurot line and V'Ten Bracha/V'Ten Tal U'Matar out of Barech Aleinu.
      Sefaria texts are tagged at load time (not cached) by `SefariaConditionTagger`
      (normalises away HTML/nikud; conservative — only paragraphs that ARE the
      insertion are tagged, so a full blessing is never dimmed by mistake).*
- [x] Rules engine: pure Kotlin, driven by `JewishDateProvider` + KosherJava predicates,
      unit-tested against known dates (Rosh Chodesh, Chanukah, Omer, Dec 4/5 + Cheshvan 7
      for V'Ten Tal, Israel vs diaspora differences).
      *Done: `data/liturgy/LiturgyEngine` over KosherJava `TefilaRules` (which already
      ships isYaalehVeyavoRecited/isAlHanissimRecited/tachanun shacharis+mincha/rain/
      hallel). Tachanun is evaluated per service (Mincha uses the erev-aware rule;
      Maariv never). 18 tests in `LiturgyEngineTest` cover all the named cases plus
      overrides, fast days, Elul L'David and the recently-switched window.*
- [x] Rendering: start with **highlight/dim, not hide**. Applicable insertions get
      emphasis + an inline "said today" chip; inapplicable ones are dimmed with a
      "not said today" note. Bold recently-switched rain text for 30 days.
      *Done: tinted secondaryContainer background + "✓ … — said today" chip vs. 0.45
      alpha + "not said today" chip, at both paragraph and section level; rain texts
      render bold for 30 days after each seasonal switch (both switch dates handled).*
- [x] Sefirat HaOmer: show today's count during the Omer.
      *Done: computed from KosherJava for any source — an OMER-tagged section shows a
      "Today is day N of the Omer · <Hebrew count>" banner (maariv's ספירת העומר
      section is tagged; Sefaria omer sections are tagged heuristically).*
- [x] Overrides (decision #3): "Advanced" section in Preferences.
      *Done: master "Smart insertions" switch, rain-text override (auto/winter/summer,
      drives both Mashiv HaRuach and V'Ten Tal pairs), and per-insertion
      Auto/Always said/Never said dropdowns for all 19 conditions. Deviation: the
      force-Israel/diaspora pin already shipped in Session 1 under "Location &
      calendar" and stays there (the Advanced section points at it) rather than being
      duplicated. Settings live in DataStore (`smart_insertions`, `rain_override`,
      `condition_overrides`) and re-rule the open tefilla live.*

## Session 3 — Nusach Ari (Chabad) via Sefaria

**Status: not started** · Independent of 1–2; small session.

Sefaria's **"Weekday Siddur Chabad"** index is confirmed to exist with a full node tree:
Shacharit (19 child nodes incl. Morning Blessings, Hodu, Pesukei Dezimra, Amidah,
Tachnun, Six Remembrances), Blessings (incl. Birkat HaMazon), Mincha, Maariv, Sefirat
HaOmer, Bedtime Shema, **Kiddush Levanah**, **Chanukah**, **Purim**. Hebrew-only — no
translation (accepted, decision #4).

- [ ] Add `CHABAD("Weekday Siddur Chabad", "Ari (Chabad)")` to `Nusach`
      (`data/sefaria/Nusach.kt`).
- [ ] Add the `Nusach.CHABAD` branch to `SefariaTefillaRepository.sefariaRefs`. Note the
      Chabad index maps MORE tefillot than the other siddurim: `KIDDUSH_LEVANA` and
      possibly `ESTHER`-adjacent Purim content can map here (other nusachim return null
      for those). Verify exact node titles against
      `api/v2/index/Weekday_Siddur_Chabad` while implementing.
- [ ] Translation UX: with no permissive translations, the translation picker/toggle
      should degrade gracefully (likely already does — verify the "no versions" path).
- [ ] **Check the Hebrew text's version license** via the versions API before shipping
      (Chabad texts are often © Kehot; download-and-cache via API is how the app already
      works, but confirm the license field and show it in the source footer).
- [ ] Fallback note: unmapped tefillot fall back to built-in *Ashkenaz* text — for
      Chabad users mark the fallback clearly in the source footer (nusach mismatch
      matters more here).

## Session 4 — Hebrew fonts (already planned)

**Status: not started** · Independent.

- [ ] Wire up the bundled fonts in `res/font/` (Taamey David/Frank CLM, Nachlieli,
      SIL Ezra, Free*) — nothing references `R.font.*` yet. Check each font's license
      file for attribution requirements (SIL OFL etc.) and add attributions.
- [ ] Font picker in Preferences (the legacy app had one); persist via DataStore;
      apply to tefilla text (Hebrew + translation may need separate treatment).
- [ ] Verify nikud/teamim render correctly per font at various sizes (pinch-to-zoom range
      8–72sp) in light and dark themes.

## Session 5 — Prayer-time notifications

**Status: not started** · Depends on Session 1.

- [ ] Opt-in notifications for selected zmanim (e.g. latest shema, mincha before shkia).
      RustyBrick/Chabad both ship this; natural fast-follow to zmanim.
- [ ] `POST_NOTIFICATIONS` runtime permission (minSdk 33 = always runtime), exact-alarm
      strategy (`AlarmManager` + daily reschedule since zmanim shift daily; consider
      WorkManager for the rescheduler), reboot persistence (`BOOT_COMPLETED`).
- [ ] Configuration UI in Preferences (which zmanim, lead time).

## Session 6 — Shabbat & Yom Tov coverage

**Status: not started** · Content-heavy; benefits from Sessions 1–2 being done.

DMJ currently ships weekday services only. Every competitor covers Shabbat.

- [ ] Add Kabbalat Shabbat, Shabbat Shacharit/Mussaf/Mincha, Havdala (start with
      Sefaria — all four siddur indexes carry Shabbat nodes; built-in assets can follow).
- [ ] Extend `TefillaType` + the three index-aligned string arrays in `strings.xml`
      + `sefariaRefs` tables per nusach (see CLAUDE.md gotchas).
- [ ] Consider drawer grouping (Weekday / Shabbat / Occasions) — the flat list gets long.
- [ ] Day-logic tie-in: on Shabbat/Yom Tov the app can suggest the right service on Home.

## Session 7 — Small differentiators: Mizrach compass + luach export

**Status: not started** · Independent; can be one session.

- [ ] Mizrach compass: rotation-vector sensor + great-circle bearing to Jerusalem
      (31.778, 35.235). Self-contained screen; even niche competitor apps bundle one.
- [ ] Luach/iCal export or "add zman to calendar" intent (ArtScroll syncs its luach).
- [ ] Do NOT build a minyan finder (needs maintained external data — deliberately skipped).

## Session 8 (stretch) — Inline halachic notes

**Status: not started** · Depends on Session 2's marker/condition infrastructure.

Research verdict: the product concept is proven (Chabad's Annotated edition shows
"strategic alerts… while scrolling"), but **no open-license instruction dataset exists**
— the Open Siddur licensing claim failed verification; Sefaria commentary licenses vary
per version. Plan for **hand-authored** content:

- [ ] Small curated set of English instructions anchored to conditions/sections (stand
      here, when to bow, what to skip if late, insertion reminders) — reuse Session 2's
      condition anchors so notes appear only when relevant.
- [ ] Store as a bundled structured asset (JSON) keyed by tefilla + section + condition.
- [ ] Toggleable in Preferences (off = clean text).
- [ ] If sourcing from Sefaria (e.g. check Peninei Halakha's license), apply the same
      per-version license filtering used for translations.

---

## Standing checklist for every session

- Follow CLAUDE.md conventions: manual DI (`provideFactory`), typed nav routes,
  lowercase resource names, the three index-aligned tefilla string arrays.
- Run `./gradlew.bat testDebugUnitTest` (and build) before finishing.
- Version is still 1.0/versionCode 1 — bump only when a release is actually cut.
- Update this file: tick boxes, set Status, note deviations.
