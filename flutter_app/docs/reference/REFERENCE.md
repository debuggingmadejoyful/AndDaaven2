# Reference screenshots (Android app, Compose)

Captured on a 1080x2400 emulator at 420 dpi, so 1 dp = 2.625 px and the screen is 411x914 dp. Date shown is 1 Kislev 5787 (Rosh Chodesh), Wednesday 11 Nov 2026. Files ending `_light` use the light theme, `_dark` the dark theme. All text source files except 04 use Sefaria library, Ashkenaz, English (default) translation, layout "Below the Hebrew".

Pixel values below are px unless marked dp. Corner radii, sp sizes and gaps are measured from the screenshots and are approximate; colours read from theme files or sampled pixels are exact. Status bar occupies the top ~74 px. The top app bar below it is 168 px (64 dp) tall, so content starts at y=242.

## Files

- 01_home_light.png: Home. Top bar (primaryContainer #C4E4F2, title in primary #1C5F80, book-glyph menu button left, kebab right). Liturgical Hebrew date centred (about 28 sp) with "1 Kislev 5787 · Parashat Toldos" under it, then four full-width buttons (Shacharit, Mincha, Ma'ariv, Berachot, bilingual labels). Buttons: x 13..1067 (5 dp side margin), 126 px (48 dp) tall, 26 px (10 dp) gap, corner radius about 10 dp, fill primary #1C5F80, white bold label.
- 02_drawer_top_light.png: Navigation drawer open. Drawer is 945 px (360 dp) wide, container #F7F2FA, scrim visible on the right. Header: 116 px logo (ic_logo, parchment with tekhelet stripes and open book) at x=74, title "Davening Made Joyful" plus Hebrew date. Items are 147 px (56 dp) rows with English left at x=74 and Hebrew right-aligned ending at x=850. Selected item (Home) is a full-pill 881x146 px at x 32..913, fill secondaryContainer #F7E4BB, with a home icon. Zmanim and Preferences rows have icons (calendar, gear) and no Hebrew. The drawer does not scroll at this height (last item ends y~1891), so there is no scrolled variant.
- 03_drawer_sefaria_light.png: Same drawer while the Sefaria source is active (the "Mincha (fast days)" row is hidden; with the built-in source it appears, see the item list in 02 for the full list).
- 04_shacharit_top_light.png: Shacharit top with the BUILT-IN text source (Hebrew only, no translation, no overflow button in the top bar, section titles underlined, right-aligned, justified body). Taken before switching to Sefaria.
- 05_prefs_scroll1_top_light.png: Preferences top. No top app bar on this screen (content scrolls from under the status bar, 42 px = 16 dp side padding). Sections: Appearance (theme dropdown), Tefilla text (source, Nusach, Translation dropdowns, Show translation switch, Translation layout dropdown, help text), start of Location & calendar. Section headings are about 28 sp. Dropdown rows are 95 px (36 dp) tall text with a trailing caret at x~1006. Switch track is primary #1C5F80 when on.
- 06_prefs_text_source_dropdown_light.png: Text source dropdown open (Built-in text / Sefaria library). Material dropdown menu anchored to the field.
- 07_download_dialog_light.png: Modal "Downloading from Sefaria" dialog ("Shacharit (1 of 5 tefillot)", "10 of 106 sections", progress bar). Appears over any screen when texts are fetched.
- 08_prefs_translation_dropdown_light.png: Translation dropdown open (None, English (default), Metsudah, Sefaria Community Translation, Simeon Singer 1915).
- 09_prefs_scroll2_light.png: Preferences scrolled: Location & calendar (Location, Israel/diaspora dropdowns and help text), Advanced header, Smart insertions switch, Rain texts dropdown, start of Per-insertion override list.
- 10_prefs_scroll3_light.png and 11_prefs_scroll4_end_light.png: Remainder of Per-insertion override rows (label left, value plus caret right, rows 105 px apart) down to the end, with the footnote text. 11 is the bottom of the screen.
- 12_shacharit_top_translation_light.png: Shacharit top with Sefaria Hebrew plus English below each paragraph. Top bar now has book glyph (left), title, kebab (x~880) and section-list icon (x~1006).
- 13_section_list_drawer_light.png: End-side (right) section list drawer, 945 px wide, scrim at left, Hebrew section names right-aligned ending x=1038, rows 147 px apart. Scrollable (about 100 sections).
- 14_section_list_drawer_scrolled_light.png: Same list scrolled partway.
- 15_tefilla_tachanun_region_light.png: Collapsed "not said today" section headers: dimmed underlined Hebrew title with a down chevron on the left of it, followed by a small chip line "Avinu Malkenu — not said today" (right aligned, about 13 sp, onSurface at reduced alpha). Below, an expanded section with normal text (Hebrew bold-keyed lines, English at 0.75x size beneath).
- 16_tefilla_yaaleh_said_today_light.png: "Said today" paragraph: rounded tinted card (x 11..1069, background #F9F1DD, corner about 12 dp) with a right-aligned chip "✓ Ya'aleh V'Yavo — said today" in primary colour (about 13 sp). Also shows instruction text in italic English and Hebrew sub-instruction lines.
- 17_tefilla_rain_blessing_light.png: Ordinary tefilla body with italic English instruction lines, Hebrew at full size, English 0.75x, section titles underlined. No chips (Sefaria rain paragraphs are not tagged).
- 18_tefilla_overflow_menu_light.png: Tefilla top-bar overflow menu open with the single item "Hide translation" (menu card at x 777..1037 near the kebab).
- 19_tefilla_dimmed_alhanissim_light.png: Not-said-today paragraphs inside an expanded section: text drawn at 0.45 alpha with the small chip line "Al HaNissim — not said today" right aligned above each.
- 20_chanuka_top_light.png: Top of Chanuka (short tefilla).
- 21_source_footer_light.png: End of Chanuka showing the centred small footer "Sefaria · Nusach Ashkenaz · Daat Siddur Ashkenaz · Sefaria Community Translation" (about 13 sp, centred, muted).
- 22_zmanim_no_location_light.png: Zmanim with no location: Hebrew date big (about 36 sp), English Hebrew date bold, Gregorian date, parasha, "No location · Diaspora", and a warning card (text plus "Use my location" button and "Or choose a city in Preferences."). Card x 74..1006.
- 23_prefs_location_dropdown_light.png: Location dropdown open (Device location plus 51 preset cities, scrollable).
- 24_zmanim_with_city_top_light.png: Zmanim with Jerusalem chosen (location preference was reset to Device location afterwards). Header block, a divider, then rows: English name 20 sp, Hebrew name 14 sp beneath, time bold right aligned x=1038, rows 137 px apart.
- 25_zmanim_with_city_scrolled_light.png and 26_zmanim_with_city_bottom_light.png: Rest of the table (Tzeis hakochavim and Tzeis 72 at bottom).
- 27_prefs_translation_layout_dropdown_light.png: Translation layout dropdown (Below the Hebrew / Side by side — Hebrew right / Side by side — Hebrew left).
- 28_tefilla_side_by_side_hebrew_right_light.png: Side-by-side layout, Hebrew right column (x 556..1059), English left column (x 22..520), two equal columns with about 36 px gap, paragraphs aligned by top.
- 29_prefs_theme_dropdown_light.png: Appearance dropdown open (System/Auto, Light, Dark).
- 30_home_dark.png: Home in dark. Background #0E1518, top bar #124A64 with title #8CCDEA, buttons #8CCDEA with dark label.
- 31_drawer_dark.png: Drawer dark: container #1D1B20, selected pill #574319 (secondaryContainer).
- 32_shacharit_top_dark.png: Shacharit top in dark (Hebrew and English on #0E1518, text #E1E3DE).
- 33_section_list_drawer_dark.png: Section list drawer in dark.
- 34_prefs_top_dark.png: Preferences top in dark.

## Palette (from app/src/main/java/tech/debuggingmadejoyful/davening/ui/theme/Color.kt)

Light: primary #1C5F80, onPrimary #FFFFFF, primaryContainer #C4E4F2, onPrimaryContainer #06202C, secondary #B5852A, secondaryContainer #F7E4BB, onSecondaryContainer #241A00, tertiary #3E6A57, background and surface #FBF7EF, onBackground and onSurface #1B1C1A, surfaceVariant #E4E2D8, onSurfaceVariant #47483F, outline #787869.

Dark: primary #8CCDEA, onPrimary #00344A, primaryContainer #124A64, onPrimaryContainer #C4E4F2, secondary #E3B24C, secondaryContainer #574319, onSecondaryContainer #F7E4BB, tertiary #A6D0BC, background and surface #0E1518, onBackground and onSurface #E1E3DE, surfaceVariant #44483F, onSurfaceVariant #C5C8BB, outline #8E9285.

Brand raw: Tekhelet #1C5F80, TekheletDeep #0F3346, TekheletBright #2F9EC4, TekheletLight #8CCDEA, Gold #E3B24C, GoldDeep #B5852A, GoldSoft #F0CD82, Parchment #F3EAD6. Dynamic colour is off. Typography is the Material 3 default (Roboto); bodyLarge 16/24 sp, titleLarge 22/28 sp, labelSmall 11/16 sp.

## Measurements worth knowing

- Tefilla body: horizontal padding about 8 dp (text spans x 21..1059), Hebrew right-to-left, justified. English translation 0.75x the Hebrew size, left-aligned, muted onSurface. Paragraph gap about 4 dp (5 px at the cell edges) with 8 dp around section titles.
- The said-today card extends 4 dp beyond the text on each side (11..1069) and the chip sits above the paragraph.
- Dim state is 0.45 alpha on the whole paragraph.
- Prefs: 16 dp side padding, 105 px (40 dp) row pitch for dropdown rows, sections separated by about 24 dp.
- The onboarding choice had not persisted (source was Built-in), so Sefaria library and English (default) were set manually in Preferences during capture.

## Not captured or caveats

- The first-launch onboarding dialog (already dismissed).
- A section-expanded "said today" Tachanun view and a Hebrew-left side-by-side variant.
- Dark-theme shots of the said/not-said chips (only the four dark screens requested).
- The drawer has no scrolled state at 1080x2400, so there is no scrolled-drawer image.
- Fast-day Mincha row appears only with the built-in source, not captured in the drawer image.
