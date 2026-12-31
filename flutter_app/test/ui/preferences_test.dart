import 'package:davening/data/calendar/israel_mode.dart';
import 'package:davening/data/liturgy/liturgy_engine.dart';
import 'package:davening/data/preferences/preference_enums.dart';
import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/data/tefilla/tefilla_condition.dart';
import 'package:davening/ui/components/whats_new_dialog.dart';
import 'package:davening/ui/preferences/attribution_screen.dart';
import 'package:davening/ui/preferences/davening_overrides_screen.dart';
import 'package:davening/ui/preferences/optional_passages_screen.dart';
import 'package:davening/ui/theme/hebrew_typeface.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui_test_harness.dart';

Future<void> choose(WidgetTester tester, String rowKey, String option) async {
  final row = find.byKey(ValueKey(rowKey));
  await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
  await tester.tap(row);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(MenuItemButton, option).last);
  await settleApp(tester);
}

Future<void> chooseCity(WidgetTester tester, String cityName, {String? query}) async {
  final row = find.byKey(const ValueKey('pref-location'));
  await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
  await tester.tap(row);
  await tester.pumpAndSettle();
  if (query != null) {
    await tester.enterText(find.byKey(const ValueKey('city-picker-search')), query);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.widgetWithText(ListTile, cityName));
  await settleApp(tester);
}

Future<void> toggle(WidgetTester tester, String rowKey) async {
  final row = find.byKey(ValueKey(rowKey));
  await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
  await tester.tap(find.descendant(of: row, matching: find.byType(Switch)));
  await settleApp(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('preferences changed in the UI persist and come back on the next launch', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final preferences = await preferencesWith({'onboarding_done': true});
    await pumpApp(tester, preferences);
    await tapDrawerItem(tester, find.text('Settings'));

    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Settings')), findsOneWidget);
    expect(find.byKey(const ValueKey('pref-translation-layout')), findsNothing);
    expect(find.byKey(const ValueKey('pref-rain')), findsNothing);

    await choose(tester, 'pref-nusach', 'Sefard');
    await toggle(tester, 'pref-show-translation');
    expect(find.byKey(const ValueKey('pref-translation-layout')), findsOneWidget);
    await choose(tester, 'pref-translation-layout', 'Side by side — Hebrew left');
    await toggle(tester, 'pref-instructions-english');
    await toggle(tester, 'pref-show-instructions');
    await choose(tester, 'pref-theme', 'Dark');
    expect(Theme.of(tester.element(find.text('Display'))).brightness, Brightness.dark);
    await toggle(tester, 'pref-keep-screen-on');
    await chooseCity(tester, 'Jerusalem');
    await choose(tester, 'pref-israel-mode', 'Diaspora');
    await choose(tester, 'pref-time-format', '24-hour');
    await toggle(tester, 'pref-show-home-zmanim');
    await toggle(tester, 'pref-analytics');

    final overridesRow = find.byKey(const ValueKey('pref-overrides'));
    await tester.scrollUntilVisible(overridesRow, -200, scrollable: find.byType(Scrollable).first);
    await tester.tap(overridesRow);
    await settleApp(tester);
    expect(find.byType(DaveningOverridesScreen), findsOneWidget);
    expect(find.text('Davening overrides'), findsOneWidget);
    await choose(tester, 'pref-rain', RainOverride.winter.displayName);
    await choose(tester, 'pref-condition-TACHANUN', 'Never said');
    await choose(tester, 'pref-condition-HALLEL', 'Always said');
    await tester.binding.handlePopRoute();
    await settleApp(tester);
    expect(find.text('3 custom'), findsOneWidget);

    final current = preferences.current;
    expect(current.themeMode, AppThemeMode.dark);
    expect(current.keepScreenOn, isFalse);
    expect(current.nusach, Nusach.sefard);
    expect(current.showTranslation, isTrue);
    expect(current.translationLayout, TranslationLayout.sideHebrewLeft);
    expect(current.showInstructions, isFalse);
    expect(current.showInstructionsInEnglish, isFalse);
    expect(current.manualCityId, 'JERUSALEM');
    expect(current.israelMode, IsraelMode.diaspora);
    expect(current.timeFormat, TimeFormatMode.hour24);
    expect(current.showHomeZmanim, isFalse);
    expect(current.rainOverride, RainOverride.winter);
    expect(current.overrideFor(TefillaCondition.tachanun), ConditionOverride.hide);
    expect(current.overrideFor(TefillaCondition.hallel), ConditionOverride.show);
    expect(current.analyticsEnabled, isFalse);

    final stored = await SharedPreferences.getInstance();
    expect(stored.getString(PreferenceKeys.conditionOverrides), 'TACHANUN=HIDE;HALLEL=SHOW');

    await toggle(tester, 'pref-smart-insertions');
    expect(preferences.current.smartInsertions, isFalse);
    expect(find.byKey(const ValueKey('pref-overrides')), findsNothing);
    await toggle(tester, 'pref-smart-insertions');

    final reloaded = PreferencesRepository.read(stored);
    expect(reloaded, preferences.current);

    await tester.pumpWidget(const SizedBox());
    final relaunched = await PreferencesRepository.load();
    await pumpApp(tester, relaunched);
    await tapDrawerItem(tester, find.text('Settings'));
    expect(find.text('Sefard'), findsOneWidget);
    expect(find.text('Side by side — Hebrew left'), findsOneWidget);
    expect(find.text('3 custom'), findsOneWidget);
    expect(find.text('Jerusalem'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('pref-theme')), matching: find.text('Dark')), findsOneWidget);
    expect(find.text('24-hour'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pref-overrides')));
    await settleApp(tester);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('pref-condition-TACHANUN')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(of: find.byKey(const ValueKey('pref-condition-TACHANUN')), matching: find.text('Never said')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('pref-overrides-reset')));
    await settleApp(tester);
    expect(relaunched.current.rainOverride, RainOverride.auto);
    expect(relaunched.current.conditionOverrides, isEmpty);
  });

  testWidgets('the Hebrew font picker previews each font and persists the choice', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final preferences = await preferencesWith({'onboarding_done': true});
    await pumpApp(tester, preferences);
    await tapDrawerItem(tester, find.text('Settings'));
    final row = find.byKey(const ValueKey('pref-hebrew-font'));
    await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
    expect(find.descendant(of: row, matching: find.textContaining('Shofar')), findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();

    for (final font in HebrewFont.values) {
      final item = find.ancestor(of: find.textContaining(RegExp('^${font.displayName}   ')), matching: find.byType(MenuItemButton));
      expect(item, findsOneWidget);
      final label = tester.widget<Text>(find.descendant(of: item, matching: find.byType(Text)).first);
      final sample = (label.textSpan! as TextSpan).children!.cast<TextSpan>().firstWhere(
            (span) => span.text == hebrewSample,
          );
      expect(sample.style!.fontFamily, font.fontFamily);
    }

    await tester.tap(find.ancestor(of: find.textContaining('Keter YG'), matching: find.byType(MenuItemButton)));
    await settleApp(tester);
    expect(preferences.current.hebrewFont, HebrewFont.keterYg);
    expect((await SharedPreferences.getInstance()).getString('hebrew_font'), 'KETER_YG');
    expect(find.descendant(of: row, matching: find.textContaining('Keter YG')), findsOneWidget);
  });

  testWidgets('the text sources entry shows the bundled attribution notes', (tester) async {
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}));
    await tapDrawerItem(tester, find.text('Settings'));
    final entry = find.byKey(const ValueKey('pref-attribution'));
    await tester.scrollUntilVisible(entry, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(entry);
    await settleApp(tester);
    expect(find.byType(AttributionScreen), findsOneWidget);
    expect(find.text('Text attribution'), findsOneWidget);
    expect(find.text('Hebrew source versions'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Fonts'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Fonts'), findsOneWidget);
    expect(find.textContaining('Siddur Veshinantam'), findsNothing);
    expect(find.textContaining('unknown'), findsNothing);

    await tester.scrollUntilVisible(find.text('Bundled licence texts'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Bundled licence texts'), findsOneWidget);

    final shofarTile = find.text('Shofar — LICENSE');
    await tester.scrollUntilVisible(shofarTile, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(shofarTile);
    await settleApp(tester);
    expect(find.textContaining('"Shofar" fonts are copyright (C) 2012 by Yoram Gnat'), findsOneWidget);

    final mitTile = find.text('Hebrew OpenType layout logic — MIT License');
    await tester.scrollUntilVisible(mitTile, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(mitTile);
    await settleApp(tester);
    expect(find.textContaining('THE SOFTWARE IS PROVIDED "AS IS"'), findsOneWidget);

    final gplTile = find.text('GNU General Public License, Version 2');
    await tester.scrollUntilVisible(gplTile, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(gplTile);
    await settleApp(tester);
    expect(find.textContaining('GNU GENERAL PUBLIC LICENSE'), findsOneWidget);
  });

  test('MarkdownBlock.parse handles bare pipe and hash lines without throwing', () {
    final blocks = MarkdownBlock.parse('#\n###\n|\n||\n# Heading\n| A | B |\n|---|---|\n| 1 | 2 |');
    expect(blocks.whereType<MarkdownHeading>().single.text, 'Heading');
    expect(blocks.whereType<MarkdownTable>().single.rows, [
      ['1', '2'],
    ]);
  });

  testWidgets('searchable city picker filters cities and supports Device location', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final preferences = await preferencesWith({'onboarding_done': true});
    await pumpApp(tester, preferences);
    await tapDrawerItem(tester, find.text('Settings'));

    final row = find.byKey(const ValueKey('pref-location'));
    await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(row);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('city-picker-search')), 'New York');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'New York (Brooklyn)'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Jerusalem'), findsNothing);

    await tester.tap(find.widgetWithText(ListTile, 'New York (Brooklyn)'));
    await settleApp(tester);
    expect(preferences.current.manualCityId, 'NEW_YORK');
    expect(find.text('New York (Brooklyn)'), findsOneWidget);

    await chooseCity(tester, 'Device location', query: 'Device');
    expect(preferences.current.manualCityId, '');
    expect(find.text('Device location'), findsOneWidget);
  });

  testWidgets('Edot HaMizrach switches davening labels to tefilla and shows translation note', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final preferences = await preferencesWith({'onboarding_done': true});
    await pumpApp(tester, preferences);
    await tapDrawerItem(tester, find.text('Settings'));

    expect(find.text('Davening overrides'), findsOneWidget);
    expect(find.text('Keep screen on while davening'), findsOneWidget);
    await tester.ensureVisible(find.text('Keep screen on while davening'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep screen on while davening'));
    await settleApp(tester);
    expect(preferences.current.keepScreenOn, isFalse);

    expect(find.text('English translation is currently included for Ashkenaz and Sefard.'), findsNothing);
    await choose(tester, 'pref-nusach', 'Edot HaMizrach');
    expect(find.text('English translation is currently included for Ashkenaz and Sefard.'), findsOneWidget);
    expect(find.text('Tefilla overrides'), findsOneWidget);
    expect(find.text('Keep screen on during tefilla'), findsOneWidget);
  });

  testWidgets('text size slider renders live Hebrew sample preview in selected font', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final preferences = await preferencesWith({'onboarding_done': true, 'hebrew_font': 'KETER_YG'});
    await pumpApp(tester, preferences);
    await tapDrawerItem(tester, find.text('Settings'));

    final sliderRow = find.byKey(const ValueKey('pref-text-size'));
    await tester.scrollUntilVisible(sliderRow, 200, scrollable: find.byType(Scrollable).first);
    final preview = tester.widget<Text>(find.descendant(of: sliderRow, matching: find.text(hebrewSample)));
    expect(preview.style!.fontFamily, 'KeterYG');
    expect(preview.style!.fontSize, 16);
  });

  testWidgets("What's new entry in Settings opens the full changelog screen", (tester) async {
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}));
    await tapDrawerItem(tester, find.text('Settings'));
    final entry = find.byKey(const ValueKey('pref-whats-new'));
    await tester.scrollUntilVisible(entry, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(entry);
    await settleApp(tester);

    expect(find.byType(ChangelogScreen), findsOneWidget);
    expect(find.text('Version 1.0.5'), findsOneWidget);
    expect(find.text('Version 1.0.4'), findsOneWidget);
    expect(find.text('Version 1.0.3'), findsOneWidget);
    expect(find.text('Version 1.0.2'), findsOneWidget);
    expect(find.text('Version 1.0.1'), findsOneWidget);
    expect(find.text('Version 1.0.0'), findsOneWidget);
  });

  test('inlineSpans turns http and https URLs into underlined tappable spans', () {
    const linkColor = Color(0xFF123456);
    final root = inlineSpans(
      'See (https://www.sefaria.org, http://example.com/a).',
      const TextStyle(fontSize: 14),
      linkColor: linkColor,
    ).single;
    final children = root.children!.cast<TextSpan>();
    final links = children.where((span) => span.recognizer is TapGestureRecognizer).toList();
    expect(links.map((span) => span.text), ['https://www.sefaria.org', 'http://example.com/a']);
    for (final link in links) {
      expect(link.style!.color, linkColor);
      expect(link.style!.decoration, TextDecoration.underline);
    }
    expect(root.toPlainText(), 'See (https://www.sefaria.org, http://example.com/a).');
  });

  testWidgets('Settings displays Optional passages summary and updates when passages are hidden', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final preferences = await preferencesWith({'onboarding_done': true});
    await pumpApp(tester, preferences);
    await tapDrawerItem(tester, find.text('Settings'));

    final optionalRow = find.byKey(const ValueKey('pref-optional-passages'));
    await tester.scrollUntilVisible(optionalRow, 200, scrollable: find.byType(Scrollable).first);
    expect(find.descendant(of: optionalRow, matching: find.text('Hide / show sections')), findsOneWidget);
    expect(find.descendant(of: optionalRow, matching: find.text('All shown')), findsOneWidget);

    await tester.tap(optionalRow);
    await settleApp(tester);
    expect(find.byType(OptionalPassagesScreen), findsOneWidget);

    await toggle(tester, 'pref-optional-shacharit_akeidah');
    await toggle(tester, 'pref-optional-berachot_state_of_israel');

    await tester.binding.handlePopRoute();
    await settleApp(tester);
    expect(find.descendant(of: optionalRow, matching: find.text('2 hidden')), findsOneWidget);
  });

  testWidgets('OptionalPassagesScreen shows nusach-appropriate passages and persists toggles', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final preferences = await preferencesWith({'onboarding_done': true});
    await pumpApp(tester, preferences);
    await tapDrawerItem(tester, find.text('Settings'));

    final optionalRow = find.byKey(const ValueKey('pref-optional-passages'));
    await tester.scrollUntilVisible(optionalRow, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(optionalRow);
    await settleApp(tester);

    expect(find.byKey(const ValueKey('pref-optional-shacharit_shesh_zechirot')), findsOneWidget);
    expect(find.byKey(const ValueKey('pref-optional-shacharit_prayer_before')), findsNothing);
    expect(find.byKey(const ValueKey('pref-optional-shacharit_petichat_eliyahu')), findsNothing);

    await toggle(tester, 'pref-show-hidden-stubs');
    await toggle(tester, 'pref-optional-shacharit_akeidah');
    await toggle(tester, 'pref-optional-berachot_state_of_israel');

    expect(preferences.current.showHiddenSectionStubs, isTrue);
    expect(preferences.current.hiddenSections, contains('shacharit_akeidah'));
    expect(preferences.current.conditionOverrides[TefillaCondition.stateOfIsrael], ConditionOverride.hide);

    final stored = await SharedPreferences.getInstance();
    expect(stored.getBool(PreferenceKeys.showHiddenSectionStubs), isTrue);
    expect(stored.getString(PreferenceKeys.hiddenSections), 'shacharit_akeidah');
    expect(stored.getString(PreferenceKeys.conditionOverrides), 'STATE_OF_ISRAEL=HIDE');

    await tester.binding.handlePopRoute();
    await settleApp(tester);
    await choose(tester, 'pref-nusach', 'Sefard');
    await tester.scrollUntilVisible(optionalRow, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(optionalRow);
    await settleApp(tester);

    expect(find.byKey(const ValueKey('pref-optional-shacharit_prayer_before')), findsOneWidget);
    expect(find.byKey(const ValueKey('pref-optional-shacharit_shesh_zechirot')), findsNothing);
    expect(find.byKey(const ValueKey('pref-optional-shacharit_petichat_eliyahu')), findsNothing);

    await tester.binding.handlePopRoute();
    await settleApp(tester);
    await choose(tester, 'pref-nusach', 'Edot HaMizrach');
    await tester.scrollUntilVisible(optionalRow, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(optionalRow);
    await settleApp(tester);

    expect(find.byKey(const ValueKey('pref-optional-shacharit_petichat_eliyahu')), findsOneWidget);
    expect(find.byKey(const ValueKey('pref-optional-shacharit_chana')), findsOneWidget);
    expect(find.byKey(const ValueKey('pref-optional-shacharit_prayer_before')), findsNothing);
    expect(find.byKey(const ValueKey('pref-optional-shacharit_shesh_zechirot')), findsNothing);
  });

  testWidgets('OptionalPassagesScreen lists non-curated hidden sections and Reset restores all', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final preferences = await preferencesWith({
      'onboarding_done': true,
      PreferenceKeys.hiddenSections: 'shacharit_pesukei_dzimra,shacharit_akeidah',
      PreferenceKeys.conditionOverrides: 'STATE_OF_ISRAEL=HIDE',
    });
    await pumpApp(tester, preferences);
    await tapDrawerItem(tester, find.text('Settings'));

    final optionalRow = find.byKey(const ValueKey('pref-optional-passages'));
    await tester.scrollUntilVisible(optionalRow, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(optionalRow);
    await settleApp(tester);

    final otherRow = find.byKey(const ValueKey('pref-optional-other-shacharit_pesukei_dzimra'));
    await tester.scrollUntilVisible(otherRow, 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Other hidden sections'), findsOneWidget);
    expect(otherRow, findsOneWidget);
    expect(find.descendant(of: otherRow, matching: find.text("Shacharit · Pesukei D'Zimra")), findsOneWidget);

    final resetButton = find.byKey(const ValueKey('pref-optional-reset'));
    expect(resetButton, findsOneWidget);
    await tester.tap(resetButton);
    await settleApp(tester);

    expect(preferences.current.hiddenSections, isEmpty);
    expect(preferences.current.conditionOverrides.containsKey(TefillaCondition.stateOfIsrael), isFalse);
    expect(find.text('Other hidden sections'), findsNothing);
    expect(otherRow, findsNothing);
    expect(resetButton, findsNothing);
  });
}
