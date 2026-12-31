import '../calendar/city_preset.dart';
import '../calendar/israel_mode.dart';
import '../calendar/zmanim_calculator.dart';
import '../liturgy/liturgy_engine.dart';
import '../tefilla/nusach.dart';
import '../tefilla/tefilla_condition.dart';
import 'preference_enums.dart';

class AppPreferences {
  const AppPreferences({
    this.themeMode = AppThemeMode.system,
    this.textSize = defaultTextSize,
    this.hebrewFont = HebrewFont.shofar,
    this.nusach = Nusach.ashkenaz,
    this.showTranslation = false,
    this.translationLayout = TranslationLayout.below,
    this.showInstructions = true,
    this.showInstructionsInEnglish = true,
    this.onboardingDone = false,
    this.manualCityId = '',
    this.israelMode = IsraelMode.auto,
    this.smartInsertions = true,
    this.rainOverride = RainOverride.auto,
    this.conditionOverrides = const {},
    this.keepScreenOn = true,
    this.analyticsEnabled = true,
    this.timeFormat = TimeFormatMode.system,
    this.showHomeZmanim = true,
    this.homeZmanim = Zman.defaultHomeZmanim,
    this.showAmidahCompass = true,
    this.lastSeenChangelogVersion = 0,
    this.hiddenSections = const {},
    this.showHiddenSectionStubs = false,
  });

  static const double defaultTextSize = 16;
  static const double minTextSize = 8;
  static const double maxTextSize = 72;

  final AppThemeMode themeMode;
  final double textSize;
  final HebrewFont hebrewFont;
  final Nusach nusach;
  final bool showTranslation;
  final TranslationLayout translationLayout;
  final bool showInstructions;
  final bool showInstructionsInEnglish;
  final bool onboardingDone;
  final String manualCityId;
  final IsraelMode israelMode;
  final bool smartInsertions;
  final RainOverride rainOverride;
  final Map<TefillaCondition, ConditionOverride> conditionOverrides;
  final bool keepScreenOn;
  final bool analyticsEnabled;
  final TimeFormatMode timeFormat;
  final bool showHomeZmanim;
  final List<Zman> homeZmanim;
  final bool showAmidahCompass;
  final int lastSeenChangelogVersion;
  final Set<String> hiddenSections;
  final bool showHiddenSectionStubs;

  CityPreset? get manualCity => CityPreset.fromId(manualCityId);

  LiturgySettings get liturgySettings => LiturgySettings(
        enabled: smartInsertions,
        rainOverride: rainOverride,
        conditionOverrides: conditionOverrides,
      );

  ConditionOverride overrideFor(TefillaCondition condition) =>
      conditionOverrides[condition] ?? ConditionOverride.auto;

  bool isSectionHidden(String groupId) => hiddenSections.contains(groupId);

  int hiddenPassagesCountFor(Nusach nusach) =>
      hiddenSections.length +
      (overrideFor(TefillaCondition.stateOfIsrael) == ConditionOverride.hide ? 1 : 0);

  AppPreferences copyWith({
    AppThemeMode? themeMode,
    double? textSize,
    HebrewFont? hebrewFont,
    Nusach? nusach,
    bool? showTranslation,
    TranslationLayout? translationLayout,
    bool? showInstructions,
    bool? showInstructionsInEnglish,
    bool? onboardingDone,
    String? manualCityId,
    IsraelMode? israelMode,
    bool? smartInsertions,
    RainOverride? rainOverride,
    Map<TefillaCondition, ConditionOverride>? conditionOverrides,
    bool? keepScreenOn,
    bool? analyticsEnabled,
    TimeFormatMode? timeFormat,
    bool? showHomeZmanim,
    List<Zman>? homeZmanim,
    bool? showAmidahCompass,
    int? lastSeenChangelogVersion,
    Set<String>? hiddenSections,
    bool? showHiddenSectionStubs,
  }) =>
      AppPreferences(
        themeMode: themeMode ?? this.themeMode,
        textSize: textSize ?? this.textSize,
        hebrewFont: hebrewFont ?? this.hebrewFont,
        nusach: nusach ?? this.nusach,
        showTranslation: showTranslation ?? this.showTranslation,
        translationLayout: translationLayout ?? this.translationLayout,
        showInstructions: showInstructions ?? this.showInstructions,
        showInstructionsInEnglish: showInstructionsInEnglish ?? this.showInstructionsInEnglish,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        manualCityId: manualCityId ?? this.manualCityId,
        israelMode: israelMode ?? this.israelMode,
        smartInsertions: smartInsertions ?? this.smartInsertions,
        rainOverride: rainOverride ?? this.rainOverride,
        conditionOverrides: conditionOverrides ?? this.conditionOverrides,
        keepScreenOn: keepScreenOn ?? this.keepScreenOn,
        analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
        timeFormat: timeFormat ?? this.timeFormat,
        showHomeZmanim: showHomeZmanim ?? this.showHomeZmanim,
        homeZmanim: homeZmanim ?? this.homeZmanim,
        showAmidahCompass: showAmidahCompass ?? this.showAmidahCompass,
        lastSeenChangelogVersion: lastSeenChangelogVersion ?? this.lastSeenChangelogVersion,
        hiddenSections: hiddenSections ?? this.hiddenSections,
        showHiddenSectionStubs: showHiddenSectionStubs ?? this.showHiddenSectionStubs,
      );

  static bool _sameZmanim(List<Zman> a, List<Zman> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameStrings(Set<String> a, Set<String> b) =>
      identical(a, b) || (a.length == b.length && a.containsAll(b));

  @override
  bool operator ==(Object other) =>
      other is AppPreferences &&
      other.themeMode == themeMode &&
      other.textSize == textSize &&
      other.hebrewFont == hebrewFont &&
      other.nusach == nusach &&
      other.showTranslation == showTranslation &&
      other.translationLayout == translationLayout &&
      other.showInstructions == showInstructions &&
      other.showInstructionsInEnglish == showInstructionsInEnglish &&
      other.onboardingDone == onboardingDone &&
      other.manualCityId == manualCityId &&
      other.israelMode == israelMode &&
      other.liturgySettings == liturgySettings &&
      other.keepScreenOn == keepScreenOn &&
      other.analyticsEnabled == analyticsEnabled &&
      other.timeFormat == timeFormat &&
      other.showHomeZmanim == showHomeZmanim &&
      _sameZmanim(other.homeZmanim, homeZmanim) &&
      other.showAmidahCompass == showAmidahCompass &&
      other.lastSeenChangelogVersion == lastSeenChangelogVersion &&
      _sameStrings(other.hiddenSections, hiddenSections) &&
      other.showHiddenSectionStubs == showHiddenSectionStubs;

  @override
  int get hashCode => Object.hashAll([
        themeMode,
        textSize,
        hebrewFont,
        nusach,
        showTranslation,
        translationLayout,
        showInstructions,
        showInstructionsInEnglish,
        onboardingDone,
        manualCityId,
        israelMode,
        liturgySettings,
        keepScreenOn,
        analyticsEnabled,
        timeFormat,
        showHomeZmanim,
        Object.hashAll(homeZmanim),
        showAmidahCompass,
        lastSeenChangelogVersion,
        Object.hashAllUnordered(hiddenSections),
        showHiddenSectionStubs,
      ]);
}
