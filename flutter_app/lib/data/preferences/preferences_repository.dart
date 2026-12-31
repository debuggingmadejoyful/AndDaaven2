import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../calendar/israel_mode.dart';
import '../calendar/zmanim_calculator.dart';
import '../liturgy/liturgy_engine.dart';
import '../tefilla/nusach.dart';
import '../tefilla/tefilla_condition.dart';
import '../tefilla/tefilla_type.dart';
import 'app_preferences.dart';
import 'preference_enums.dart';
import 'tefilla_place.dart';

abstract final class PreferenceKeys {
  static const String theme = 'dark_light_theme';
  static const String textSize = 'text_size';
  static const String hebrewFont = 'hebrew_font';
  static const String nusach = 'nusach';
  static const String showTranslation = 'show_translation';
  static const String translationLayout = 'translation_layout';
  static const String showInstructions = 'show_instructions';
  static const String showInstructionsInEnglish = 'show_instructions_in_english';
  static const String onboardingDone = 'onboarding_done';
  static const String manualCity = 'manual_city';
  static const String israelMode = 'israel_mode';
  static const String smartInsertions = 'smart_insertions';
  static const String rainOverride = 'rain_override';
  static const String conditionOverrides = 'condition_overrides';
  static const String keepScreenOn = 'keep_screen_on';
  static const String analyticsEnabled = 'analytics_enabled';
  static const String timeFormat = 'time_format';
  static const String showHomeZmanim = 'show_home_zmanim';
  static const String homeZmanim = 'home_zmanim';
  static const String showAmidahCompass = 'show_amidah_compass';
  static const String lastSeenChangelogVersion = 'last_seen_changelog_version';
  static const String activeTefilla = 'active_tefilla';
  static const String tefillaScrollPositions = 'tefilla_scroll_positions';
  static const String hiddenSections = 'hidden_sections';
  static const String showHiddenSectionStubs = 'show_hidden_section_stubs';
}

class PreferencesRepository {
  PreferencesRepository(this._preferences) : _current = read(_preferences);

  static Future<PreferencesRepository> load() async =>
      PreferencesRepository(await SharedPreferences.getInstance());

  final SharedPreferences _preferences;
  final StreamController<AppPreferences> _changes = StreamController<AppPreferences>.broadcast();
  AppPreferences _current;

  AppPreferences get current => _current;

  Stream<AppPreferences> get changes => _changes.stream;

  Future<void> dispose() => _changes.close();

  static AppPreferences read(SharedPreferences preferences) {
    const defaults = AppPreferences();
    final textSize = preferences.getDouble(PreferenceKeys.textSize) ?? defaults.textSize;
    return AppPreferences(
      themeMode: AppThemeMode.fromKey(preferences.getString(PreferenceKeys.theme)),
      textSize: clampTextSize(textSize),
      hebrewFont: HebrewFont.fromKey(preferences.getString(PreferenceKeys.hebrewFont)),
      nusach: Nusach.fromId(preferences.getString(PreferenceKeys.nusach)) ?? defaults.nusach,
      showTranslation: preferences.getBool(PreferenceKeys.showTranslation) ?? defaults.showTranslation,
      translationLayout: TranslationLayout.fromKey(preferences.getString(PreferenceKeys.translationLayout)),
      showInstructions: preferences.getBool(PreferenceKeys.showInstructions) ?? defaults.showInstructions,
      showInstructionsInEnglish:
          preferences.getBool(PreferenceKeys.showInstructionsInEnglish) ?? defaults.showInstructionsInEnglish,
      onboardingDone: preferences.getBool(PreferenceKeys.onboardingDone) ?? defaults.onboardingDone,
      manualCityId: preferences.getString(PreferenceKeys.manualCity) ?? defaults.manualCityId,
      israelMode: IsraelMode.fromKey(preferences.getString(PreferenceKeys.israelMode)),
      smartInsertions: preferences.getBool(PreferenceKeys.smartInsertions) ?? defaults.smartInsertions,
      rainOverride: RainOverride.fromKey(preferences.getString(PreferenceKeys.rainOverride)),
      conditionOverrides: parseConditionOverrides(preferences.getString(PreferenceKeys.conditionOverrides) ?? ''),
      keepScreenOn: preferences.getBool(PreferenceKeys.keepScreenOn) ?? defaults.keepScreenOn,
      analyticsEnabled: preferences.getBool(PreferenceKeys.analyticsEnabled) ?? defaults.analyticsEnabled,
      timeFormat: TimeFormatMode.fromKey(preferences.getString(PreferenceKeys.timeFormat)),
      showHomeZmanim: preferences.getBool(PreferenceKeys.showHomeZmanim) ?? defaults.showHomeZmanim,
      homeZmanim: parseHomeZmanim(preferences.getString(PreferenceKeys.homeZmanim)),
      showAmidahCompass: preferences.getBool(PreferenceKeys.showAmidahCompass) ?? defaults.showAmidahCompass,
      lastSeenChangelogVersion:
          preferences.getInt(PreferenceKeys.lastSeenChangelogVersion) ?? defaults.lastSeenChangelogVersion,
      hiddenSections: parseHiddenSections(preferences.getString(PreferenceKeys.hiddenSections)),
      showHiddenSectionStubs:
          preferences.getBool(PreferenceKeys.showHiddenSectionStubs) ?? defaults.showHiddenSectionStubs,
    );
  }

  static double clampTextSize(double size) {
    if (size.isNaN) return AppPreferences.defaultTextSize;
    if (size < AppPreferences.minTextSize) return AppPreferences.minTextSize;
    if (size > AppPreferences.maxTextSize) return AppPreferences.maxTextSize;
    return size;
  }

  static Map<TefillaCondition, ConditionOverride> parseConditionOverrides(String encoded) {
    final result = <TefillaCondition, ConditionOverride>{};
    for (final entry in encoded.split(';')) {
      final parts = entry.split('=');
      if (parts.length != 2) continue;
      final condition = TefillaCondition.fromKey(parts[0]);
      final override = ConditionOverride.fromKey(parts[1]);
      if (condition == null || override == null) continue;
      result[condition] = override;
    }
    return Map.unmodifiable(result);
  }

  static String encodeConditionOverrides(Map<TefillaCondition, ConditionOverride> overrides) => [
        for (final condition in TefillaCondition.values)
          if (overrides[condition] != null && overrides[condition] != ConditionOverride.auto)
            '${condition.key}=${overrides[condition]!.key}',
      ].join(';');

  static List<Zman> normalizeHomeZmanim(Iterable<Zman> zmanim) {
    final selected = zmanim.toSet();
    final ordered = [
      for (final zman in Zman.values)
        if (selected.contains(zman)) zman,
    ];
    return ordered.isEmpty ? Zman.defaultHomeZmanim : List.unmodifiable(ordered);
  }

  static List<Zman> parseHomeZmanim(String? encoded) {
    if (encoded == null || encoded.isEmpty) return Zman.defaultHomeZmanim;
    final parsed = <Zman>[];
    for (final token in encoded.split(',')) {
      final zman = Zman.fromKey(token.trim());
      if (zman != null) parsed.add(zman);
    }
    return normalizeHomeZmanim(parsed);
  }

  static String encodeHomeZmanim(Iterable<Zman> zmanim) =>
      normalizeHomeZmanim(zmanim).map((zman) => zman.key).join(',');

  static Set<String> parseHiddenSections(String? encoded) {
    if (encoded == null || encoded.isEmpty) return const {};
    final parsed = <String>{};
    for (final token in encoded.split(',')) {
      final trimmed = token.trim();
      if (trimmed.isNotEmpty) parsed.add(trimmed);
    }
    return parsed.isEmpty ? const {} : Set.unmodifiable(parsed);
  }

  static String encodeHiddenSections(Iterable<String> ids) {
    final unique = [
      for (final id in ids.toSet())
        if (id.trim().isNotEmpty) id.trim(),
    ]..sort();
    return unique.join(',');
  }

  void _emit(AppPreferences next) {
    _current = next;
    if (!_changes.isClosed) _changes.add(next);
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _preferences.setString(PreferenceKeys.theme, mode.key);
    _emit(_current.copyWith(themeMode: mode));
  }

  Future<void> setTextSize(double size) async {
    final clamped = clampTextSize(size);
    await _preferences.setDouble(PreferenceKeys.textSize, clamped);
    _emit(_current.copyWith(textSize: clamped));
  }

  Future<void> setHebrewFont(HebrewFont font) async {
    await _preferences.setString(PreferenceKeys.hebrewFont, font.key);
    _emit(_current.copyWith(hebrewFont: font));
  }

  Future<void> setNusach(Nusach nusach) async {
    await _preferences.setString(PreferenceKeys.nusach, nusach.id);
    _emit(_current.copyWith(nusach: nusach));
  }

  Future<void> setShowTranslation(bool show) async {
    await _preferences.setBool(PreferenceKeys.showTranslation, show);
    _emit(_current.copyWith(showTranslation: show));
  }

  Future<void> setTranslationLayout(TranslationLayout layout) async {
    await _preferences.setString(PreferenceKeys.translationLayout, layout.key);
    _emit(_current.copyWith(translationLayout: layout));
  }

  Future<void> setShowInstructions(bool show) async {
    await _preferences.setBool(PreferenceKeys.showInstructions, show);
    _emit(_current.copyWith(showInstructions: show));
  }

  Future<void> setShowInstructionsInEnglish(bool show) async {
    await _preferences.setBool(PreferenceKeys.showInstructionsInEnglish, show);
    _emit(_current.copyWith(showInstructionsInEnglish: show));
  }

  Future<void> setOnboardingDone() async {
    await _preferences.setBool(PreferenceKeys.onboardingDone, true);
    _emit(_current.copyWith(onboardingDone: true));
  }

  Future<void> setManualCityId(String cityId) async {
    await _preferences.setString(PreferenceKeys.manualCity, cityId);
    _emit(_current.copyWith(manualCityId: cityId));
  }

  Future<void> setIsraelMode(IsraelMode mode) async {
    await _preferences.setString(PreferenceKeys.israelMode, mode.key);
    _emit(_current.copyWith(israelMode: mode));
  }

  Future<void> setSmartInsertions(bool enabled) async {
    await _preferences.setBool(PreferenceKeys.smartInsertions, enabled);
    _emit(_current.copyWith(smartInsertions: enabled));
  }

  Future<void> setRainOverride(RainOverride override) async {
    await _preferences.setString(PreferenceKeys.rainOverride, override.key);
    _emit(_current.copyWith(rainOverride: override));
  }

  Future<void> setConditionOverride(TefillaCondition condition, ConditionOverride override) async {
    final next = Map<TefillaCondition, ConditionOverride>.of(_current.conditionOverrides);
    if (override == ConditionOverride.auto) {
      next.remove(condition);
    } else {
      next[condition] = override;
    }
    await _preferences.setString(PreferenceKeys.conditionOverrides, encodeConditionOverrides(next));
    _emit(_current.copyWith(conditionOverrides: Map.unmodifiable(next)));
  }

  Future<void> setKeepScreenOn(bool enabled) async {
    await _preferences.setBool(PreferenceKeys.keepScreenOn, enabled);
    _emit(_current.copyWith(keepScreenOn: enabled));
  }

  Future<void> setAnalyticsEnabled(bool enabled) async {
    await _preferences.setBool(PreferenceKeys.analyticsEnabled, enabled);
    _emit(_current.copyWith(analyticsEnabled: enabled));
  }

  Future<void> setTimeFormat(TimeFormatMode mode) async {
    await _preferences.setString(PreferenceKeys.timeFormat, mode.key);
    _emit(_current.copyWith(timeFormat: mode));
  }

  Future<void> setShowHomeZmanim(bool show) async {
    await _preferences.setBool(PreferenceKeys.showHomeZmanim, show);
    _emit(_current.copyWith(showHomeZmanim: show));
  }

  Future<void> setHomeZmanim(Iterable<Zman> zmanim) async {
    final normalized = normalizeHomeZmanim(zmanim);
    await _preferences.setString(PreferenceKeys.homeZmanim, encodeHomeZmanim(normalized));
    _emit(_current.copyWith(homeZmanim: normalized));
  }

  Future<void> setShowAmidahCompass(bool show) async {
    await _preferences.setBool(PreferenceKeys.showAmidahCompass, show);
    _emit(_current.copyWith(showAmidahCompass: show));
  }

  Future<void> setLastSeenChangelogVersion(int version) async {
    await _preferences.setInt(PreferenceKeys.lastSeenChangelogVersion, version);
    _emit(_current.copyWith(lastSeenChangelogVersion: version));
  }

  Future<void> setSectionHidden(String groupId, bool hidden) async {
    final next = Set<String>.of(_current.hiddenSections);
    if (!groupId.contains('::')) {
      final prefix = '$groupId::';
      next.removeWhere((id) => id.startsWith(prefix));
    }
    if (hidden) {
      next.add(groupId);
    } else {
      next.remove(groupId);
    }
    final unmodifiable = next.isEmpty ? const <String>{} : Set<String>.unmodifiable(next);
    await _preferences.setString(PreferenceKeys.hiddenSections, encodeHiddenSections(unmodifiable));
    _emit(_current.copyWith(hiddenSections: unmodifiable));
  }

  Future<void> setSubSectionHidden({
    required String parentGroupId,
    required String subSectionId,
    required Iterable<String> allSubSectionIds,
    required bool hidden,
  }) async {
    final next = Set<String>.of(_current.hiddenSections);
    if (next.remove(parentGroupId)) {
      if (!hidden) {
        for (final siblingId in allSubSectionIds) {
          if (siblingId != subSectionId) next.add(siblingId);
        }
      } else {
        next.add(parentGroupId);
      }
    } else if (hidden) {
      next.add(subSectionId);
    } else {
      next.remove(subSectionId);
    }
    final unmodifiable = next.isEmpty ? const <String>{} : Set<String>.unmodifiable(next);
    await _preferences.setString(PreferenceKeys.hiddenSections, encodeHiddenSections(unmodifiable));
    _emit(_current.copyWith(hiddenSections: unmodifiable));
  }

  Future<void> setShowHiddenSectionStubs(bool show) async {
    await _preferences.setBool(PreferenceKeys.showHiddenSectionStubs, show);
    _emit(_current.copyWith(showHiddenSectionStubs: show));
  }

  Future<void> resetHiddenSections() async {
    await _preferences.remove(PreferenceKeys.hiddenSections);
    var nextOverrides = _current.conditionOverrides;
    if (_current.overrideFor(TefillaCondition.stateOfIsrael) == ConditionOverride.hide) {
      final updated = Map<TefillaCondition, ConditionOverride>.of(_current.conditionOverrides)
        ..remove(TefillaCondition.stateOfIsrael);
      nextOverrides = Map.unmodifiable(updated);
      await _preferences.setString(
        PreferenceKeys.conditionOverrides,
        encodeConditionOverrides(nextOverrides),
      );
    }
    _emit(_current.copyWith(hiddenSections: const {}, conditionOverrides: nextOverrides));
  }

  TefillaType? readActiveTefilla(DateTime now) =>
      decodeActiveTefilla(_preferences.getString(PreferenceKeys.activeTefilla), now);

  Future<void> setActiveTefilla(TefillaType? type, DateTime now) async {
    if (type == null) {
      await _preferences.remove(PreferenceKeys.activeTefilla);
    } else {
      await _preferences.setString(PreferenceKeys.activeTefilla, encodeActiveTefilla(type, now));
    }
  }

  Map<TefillaType, TefillaScrollAnchor> readScrollPositions(DateTime now) =>
      decodeScrollPositions(_preferences.getString(PreferenceKeys.tefillaScrollPositions), now);

  Future<void> saveScrollPositions(Map<TefillaType, TefillaScrollAnchor> positions) async {
    if (positions.isEmpty) {
      await _preferences.remove(PreferenceKeys.tefillaScrollPositions);
    } else {
      await _preferences.setString(
        PreferenceKeys.tefillaScrollPositions,
        encodeScrollPositions(positions),
      );
    }
  }
}
