import '../calendar/city_preset.dart';
import '../calendar/israel_mode.dart';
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
    this.showTranslation = true,
    this.translationLayout = TranslationLayout.below,
    this.showInstructions = false,
    this.onboardingDone = false,
    this.manualCityId = '',
    this.israelMode = IsraelMode.auto,
    this.smartInsertions = true,
    this.rainOverride = RainOverride.auto,
    this.conditionOverrides = const {},
    this.keepScreenOn = true,
    this.analyticsEnabled = true,
    this.timeFormat = TimeFormatMode.system,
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
  final bool onboardingDone;
  final String manualCityId;
  final IsraelMode israelMode;
  final bool smartInsertions;
  final RainOverride rainOverride;
  final Map<TefillaCondition, ConditionOverride> conditionOverrides;
  final bool keepScreenOn;
  final bool analyticsEnabled;
  final TimeFormatMode timeFormat;

  CityPreset? get manualCity => CityPreset.fromId(manualCityId);

  LiturgySettings get liturgySettings => LiturgySettings(
        enabled: smartInsertions,
        rainOverride: rainOverride,
        conditionOverrides: conditionOverrides,
      );

  ConditionOverride overrideFor(TefillaCondition condition) =>
      conditionOverrides[condition] ?? ConditionOverride.auto;

  AppPreferences copyWith({
    AppThemeMode? themeMode,
    double? textSize,
    HebrewFont? hebrewFont,
    Nusach? nusach,
    bool? showTranslation,
    TranslationLayout? translationLayout,
    bool? showInstructions,
    bool? onboardingDone,
    String? manualCityId,
    IsraelMode? israelMode,
    bool? smartInsertions,
    RainOverride? rainOverride,
    Map<TefillaCondition, ConditionOverride>? conditionOverrides,
    bool? keepScreenOn,
    bool? analyticsEnabled,
    TimeFormatMode? timeFormat,
  }) =>
      AppPreferences(
        themeMode: themeMode ?? this.themeMode,
        textSize: textSize ?? this.textSize,
        hebrewFont: hebrewFont ?? this.hebrewFont,
        nusach: nusach ?? this.nusach,
        showTranslation: showTranslation ?? this.showTranslation,
        translationLayout: translationLayout ?? this.translationLayout,
        showInstructions: showInstructions ?? this.showInstructions,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        manualCityId: manualCityId ?? this.manualCityId,
        israelMode: israelMode ?? this.israelMode,
        smartInsertions: smartInsertions ?? this.smartInsertions,
        rainOverride: rainOverride ?? this.rainOverride,
        conditionOverrides: conditionOverrides ?? this.conditionOverrides,
        keepScreenOn: keepScreenOn ?? this.keepScreenOn,
        analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
        timeFormat: timeFormat ?? this.timeFormat,
      );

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
      other.onboardingDone == onboardingDone &&
      other.manualCityId == manualCityId &&
      other.israelMode == israelMode &&
      other.liturgySettings == liturgySettings &&
      other.keepScreenOn == keepScreenOn &&
      other.analyticsEnabled == analyticsEnabled &&
      other.timeFormat == timeFormat;

  @override
  int get hashCode => Object.hash(
        themeMode,
        textSize,
        hebrewFont,
        nusach,
        showTranslation,
        translationLayout,
        showInstructions,
        onboardingDone,
        manualCityId,
        israelMode,
        liturgySettings,
        keepScreenOn,
        analyticsEnabled,
        timeFormat,
      );
}
