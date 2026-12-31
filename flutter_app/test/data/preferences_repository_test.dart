import 'package:davening/data/calendar/city_preset.dart';
import 'package:davening/data/calendar/israel_mode.dart';
import 'package:davening/data/calendar/zmanim_calculator.dart';
import 'package:davening/data/liturgy/liturgy_engine.dart';
import 'package:davening/data/preferences/app_preferences.dart';
import 'package:davening/data/preferences/preference_enums.dart';
import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/preferences/tefilla_place.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/data/tefilla/tefilla_condition.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PreferencesRepository> repositoryWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return PreferencesRepository.load();
}

void main() {
  test('defaults use instructions in English on and prayer translation off', () async {
    final preferences = (await repositoryWith({})).current;
    expect(preferences.themeMode, AppThemeMode.system);
    expect(preferences.textSize, 16);
    expect(preferences.hebrewFont, HebrewFont.shofar);
    expect(preferences.nusach, Nusach.ashkenaz);
    expect(preferences.showTranslation, isFalse);
    expect(preferences.translationLayout, TranslationLayout.below);
    expect(preferences.showInstructions, isTrue);
    expect(preferences.showInstructionsInEnglish, isTrue);
    expect(preferences.onboardingDone, isFalse);
    expect(preferences.manualCityId, '');
    expect(preferences.manualCity, isNull);
    expect(preferences.israelMode, IsraelMode.auto);
    expect(preferences.smartInsertions, isTrue);
    expect(preferences.rainOverride, RainOverride.auto);
    expect(preferences.conditionOverrides, isEmpty);
    expect(preferences.liturgySettings, const LiturgySettings());
    expect(preferences.keepScreenOn, isTrue);
    expect(preferences.analyticsEnabled, isTrue);
    expect(preferences.timeFormat, TimeFormatMode.system);
    expect(preferences.showHomeZmanim, isTrue);
    expect(preferences.homeZmanim, Zman.defaultHomeZmanim);
    expect(preferences.hiddenSections, isEmpty);
    expect(preferences.showHiddenSectionStubs, isFalse);
  });

  test('values stored under the Kotlin keys are read back', () async {
    final preferences = (await repositoryWith({
      'dark_light_theme': 'DARK',
      'text_size': 22.0,
      'hebrew_font': 'TAAMEY_D',
      'nusach': 'edot_hamizrach',
      'show_translation': false,
      'translation_layout': 'SIDE_HEBREW_LEFT',
      'onboarding_done': true,
      'manual_city': 'JERUSALEM',
      'israel_mode': 'DIASPORA',
      'smart_insertions': false,
      'rain_override': 'WINTER',
      'condition_overrides': 'TACHANUN=HIDE;HALLEL=SHOW;BOGUS=SHOW;OMER=MAYBE',
      'keep_screen_on': false,
      'analytics_enabled': false,
      'time_format': '12H',
      'show_instructions': false,
      'show_instructions_in_english': false,
      'show_home_zmanim': false,
      'home_zmanim': 'TZEIS_72,SHEMA_MGA,BOGUS,TEFILLA_MGA',
    }))
        .current;
    expect(preferences.themeMode, AppThemeMode.dark);
    expect(preferences.textSize, 22);
    expect(preferences.hebrewFont, HebrewFont.taameyD);
    expect(preferences.nusach, Nusach.edotHamizrach);
    expect(preferences.showTranslation, isFalse);
    expect(preferences.translationLayout, TranslationLayout.sideHebrewLeft);
    expect(preferences.showInstructions, isFalse);
    expect(preferences.showInstructionsInEnglish, isFalse);
    expect(preferences.onboardingDone, isTrue);
    expect(preferences.manualCity, CityPreset.jerusalem);
    expect(preferences.israelMode, IsraelMode.diaspora);
    expect(preferences.smartInsertions, isFalse);
    expect(preferences.rainOverride, RainOverride.winter);
    expect(preferences.conditionOverrides, {
      TefillaCondition.tachanun: ConditionOverride.hide,
      TefillaCondition.hallel: ConditionOverride.show,
    });
    expect(preferences.liturgySettings.enabled, isFalse);
    expect(preferences.keepScreenOn, isFalse);
    expect(preferences.analyticsEnabled, isFalse);
    expect(preferences.timeFormat, TimeFormatMode.hour12);
    expect(preferences.showHomeZmanim, isFalse);
    expect(preferences.homeZmanim, [Zman.shemaMga, Zman.tefillaMga, Zman.tzeis72]);
  });

  test('setters persist, update current and emit on the change stream', () async {
    final repository = await repositoryWith({});
    final emitted = <AppPreferences>[];
    final subscription = repository.changes.listen(emitted.add);

    await repository.setThemeMode(AppThemeMode.light);
    await repository.setTextSize(30);
    await repository.setNusach(Nusach.sefard);
    await repository.setShowTranslation(true);
    await repository.setTranslationLayout(TranslationLayout.sideHebrewRight);
    await repository.setShowInstructions(false);
    await repository.setShowInstructionsInEnglish(false);
    await repository.setOnboardingDone();
    await repository.setManualCityId('LONDON');
    await repository.setIsraelMode(IsraelMode.israel);
    await repository.setSmartInsertions(false);
    await repository.setRainOverride(RainOverride.summer);
    await repository.setConditionOverride(TefillaCondition.omer, ConditionOverride.hide);
    await repository.setKeepScreenOn(false);
    await repository.setAnalyticsEnabled(false);
    await repository.setTimeFormat(TimeFormatMode.hour24);
    await repository.setShowHomeZmanim(false);
    await repository.setHomeZmanim([Zman.sunset, Zman.shemaMga]);
    await Future<void>.delayed(Duration.zero);

    expect(emitted, hasLength(18));
    expect(emitted.last, repository.current);

    final reloaded = PreferencesRepository.read(await SharedPreferences.getInstance());
    expect(reloaded, repository.current);
    expect(reloaded.themeMode, AppThemeMode.light);
    expect(reloaded.textSize, 30);
    expect(reloaded.nusach, Nusach.sefard);
    expect(reloaded.showTranslation, isTrue);
    expect(reloaded.translationLayout, TranslationLayout.sideHebrewRight);
    expect(reloaded.showInstructions, isFalse);
    expect(reloaded.showInstructionsInEnglish, isFalse);
    expect(reloaded.manualCity, CityPreset.london);
    expect(reloaded.israelMode, IsraelMode.israel);
    expect(reloaded.rainOverride, RainOverride.summer);
    expect(reloaded.overrideFor(TefillaCondition.omer), ConditionOverride.hide);
    expect(reloaded.keepScreenOn, isFalse);
    expect(reloaded.analyticsEnabled, isFalse);
    expect(reloaded.timeFormat, TimeFormatMode.hour24);
    expect(reloaded.showHomeZmanim, isFalse);
    expect(reloaded.homeZmanim, [Zman.shemaMga, Zman.sunset]);
    await subscription.cancel();
  });

  test('time format persists under stable keys and falls back to system', () async {
    expect([for (final mode in TimeFormatMode.values) mode.key], ['SYSTEM', '24H', '12H']);
    expect((await repositoryWith({'time_format': 'INVALID'})).current.timeFormat, TimeFormatMode.system);
  });

  test('text size is clamped to 8..72', () async {
    final repository = await repositoryWith({'text_size': 400.0});
    expect(repository.current.textSize, 72);
    await repository.setTextSize(2);
    expect(repository.current.textSize, 8);
  });

  test('condition overrides encode as NAME=VALUE pairs and drop AUTO entries', () async {
    final repository = await repositoryWith({});
    await repository.setConditionOverride(TefillaCondition.tachanun, ConditionOverride.show);
    await repository.setConditionOverride(TefillaCondition.hallel, ConditionOverride.hide);
    final stored = (await SharedPreferences.getInstance()).getString('condition_overrides');
    expect(stored, 'TACHANUN=SHOW;HALLEL=HIDE');

    await repository.setConditionOverride(TefillaCondition.tachanun, ConditionOverride.auto);
    expect((await SharedPreferences.getInstance()).getString('condition_overrides'), 'HALLEL=HIDE');
    expect(repository.current.conditionOverrides, {TefillaCondition.hallel: ConditionOverride.hide});
  });

  test('hebrew font persists under stable keys and falls back to Shofar', () async {
    expect([for (final font in HebrewFont.values) font.key], [
      'SHOFAR',
      'KETER_YG',
      'TAAMEY_D',
      'TAAMEY_DAVID_CLM',
      'SYSTEM',
    ]);
    expect((await repositoryWith({'hebrew_font': 'COMIC_SANS'})).current.hebrewFont, HebrewFont.shofar);

    final repository = await repositoryWith({});
    final emitted = <AppPreferences>[];
    final subscription = repository.changes.listen(emitted.add);
    for (final font in HebrewFont.values) {
      await repository.setHebrewFont(font);
      final stored = await SharedPreferences.getInstance();
      expect(stored.getString('hebrew_font'), font.key);
      expect(PreferencesRepository.read(stored).hebrewFont, font);
      expect(repository.current.hebrewFont, font);
    }
    await Future<void>.delayed(Duration.zero);
    expect([for (final preferences in emitted) preferences.hebrewFont], HebrewFont.values);
    expect(repository.current, isNot(repository.current.copyWith(hebrewFont: HebrewFont.shofar)));
    await subscription.cancel();
  });

  test('active tefilla and scroll positions persist and expire after timeout', () async {
    final start = DateTime.utc(2026, 12, 30, 8, 0);
    final repository = await repositoryWith({});

    await repository.setActiveTefilla(TefillaType.shacharit, start);
    await repository.saveScrollPositions({
      TefillaType.shacharit: TefillaScrollAnchor(
        order: 200010,
        top: -48.5,
        updatedAtMs: start.millisecondsSinceEpoch,
      ),
    });

    final reloaded = await PreferencesRepository.load();
    final stillFresh = start.add(const Duration(minutes: 45));
    expect(reloaded.readActiveTefilla(stillFresh), TefillaType.shacharit);
    final positions = reloaded.readScrollPositions(stillFresh);
    expect(positions[TefillaType.shacharit]?.order, 200010);
    expect(positions[TefillaType.shacharit]?.top, -48.5);

    final expired = start.add(tefillaPlaceTimeout + const Duration(minutes: 1));
    expect(reloaded.readActiveTefilla(expired), isNull);
    expect(reloaded.readScrollPositions(expired), isEmpty);

    await reloaded.setActiveTefilla(null, stillFresh);
    expect(reloaded.readActiveTefilla(stillFresh), isNull);
  });

  test('setSectionHidden adds and removes sorted unique IDs and persists across reload', () async {
    final repository = await repositoryWith({});
    await repository.setSectionHidden('shacharit_korbanot', true);
    await repository.setSectionHidden('shacharit_akeidah', true);
    await repository.setSectionHidden('shacharit_korbanot', true);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PreferenceKeys.hiddenSections), 'shacharit_akeidah,shacharit_korbanot');

    final reloaded = await PreferencesRepository.load();
    expect(reloaded.current.hiddenSections, {'shacharit_akeidah', 'shacharit_korbanot'});
    expect(reloaded.current.isSectionHidden('shacharit_akeidah'), isTrue);
    expect(reloaded.current.isSectionHidden('shacharit_korbanot'), isTrue);

    await reloaded.setSectionHidden('shacharit_akeidah', false);
    expect((await SharedPreferences.getInstance()).getString(PreferenceKeys.hiddenSections), 'shacharit_korbanot');

    final afterRemove = await PreferencesRepository.load();
    expect(afterRemove.current.hiddenSections, {'shacharit_korbanot'});
    expect(afterRemove.current.isSectionHidden('shacharit_akeidah'), isFalse);

    await afterRemove.setSectionHidden('shacharit_korbanot', false);
    expect(afterRemove.current.hiddenSections, isEmpty);
    expect((await PreferencesRepository.load()).current.hiddenSections, isEmpty);
  });

  test('parseHiddenSections trims whitespace and ignores empty tokens', () {
    expect(PreferencesRepository.parseHiddenSections(null), isEmpty);
    expect(PreferencesRepository.parseHiddenSections(''), isEmpty);
    expect(PreferencesRepository.parseHiddenSections(' ,  , '), isEmpty);
    expect(
      PreferencesRepository.parseHiddenSections(' shacharit_korbanot , , shacharit_akeidah , shacharit_korbanot '),
      {'shacharit_korbanot', 'shacharit_akeidah'},
    );
    expect(
      PreferencesRepository.encodeHiddenSections(['b', 'a', ' ', 'b']),
      'a,b',
    );
  });

  test('setShowHiddenSectionStubs persists across reload', () async {
    final repository = await repositoryWith({});
    expect(repository.current.showHiddenSectionStubs, isFalse);

    await repository.setShowHiddenSectionStubs(true);
    expect(repository.current.showHiddenSectionStubs, isTrue);
    expect((await PreferencesRepository.load()).current.showHiddenSectionStubs, isTrue);

    await repository.setShowHiddenSectionStubs(false);
    expect((await PreferencesRepository.load()).current.showHiddenSectionStubs, isFalse);
  });

  test('resetHiddenSections clears hiddenSections and hidden stateOfIsrael while keeping other overrides', () async {
    final repository = await repositoryWith({});
    await repository.setSectionHidden('shacharit_akeidah', true);
    await repository.setSectionHidden('mincha_korbanot', true);
    await repository.setConditionOverride(TefillaCondition.stateOfIsrael, ConditionOverride.hide);
    await repository.setConditionOverride(TefillaCondition.tachanun, ConditionOverride.hide);

    await repository.resetHiddenSections();
    expect(repository.current.hiddenSections, isEmpty);
    expect(repository.current.overrideFor(TefillaCondition.stateOfIsrael), ConditionOverride.auto);
    expect(repository.current.overrideFor(TefillaCondition.tachanun), ConditionOverride.hide);

    final reloaded = await PreferencesRepository.load();
    expect(reloaded.current.hiddenSections, isEmpty);
    expect(reloaded.current.overrideFor(TefillaCondition.stateOfIsrael), ConditionOverride.auto);
    expect(reloaded.current.overrideFor(TefillaCondition.tachanun), ConditionOverride.hide);
  });

  test('hiddenPassagesCountFor counts hiddenSections and hidden stateOfIsrael override', () {
    const base = AppPreferences();
    expect(base.hiddenPassagesCountFor(Nusach.ashkenaz), 0);

    final withSections = base.copyWith(hiddenSections: {'shacharit_akeidah', 'mincha_korbanot'});
    expect(withSections.hiddenPassagesCountFor(Nusach.ashkenaz), 2);

    final withHiddenIsrael = withSections.copyWith(
      conditionOverrides: {TefillaCondition.stateOfIsrael: ConditionOverride.hide},
    );
    expect(withHiddenIsrael.hiddenPassagesCountFor(Nusach.sefard), 3);

    final withShownIsrael = withSections.copyWith(
      conditionOverrides: {
        TefillaCondition.stateOfIsrael: ConditionOverride.show,
        TefillaCondition.tachanun: ConditionOverride.hide,
      },
    );
    expect(withShownIsrael.hiddenPassagesCountFor(Nusach.edotHamizrach), 2);
  });
}
