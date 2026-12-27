enum AppThemeMode {
  system('AUTO', 'System/Auto'),
  light('LIGHT', 'Light'),
  dark('DARK', 'Dark');

  const AppThemeMode(this.key, this.displayName);

  final String key;
  final String displayName;

  static AppThemeMode fromKey(String? key) {
    for (final mode in values) {
      if (mode.key == key) return mode;
    }
    return AppThemeMode.system;
  }
}

enum TranslationLayout {
  below('BELOW', 'Below the Hebrew'),
  sideHebrewRight('SIDE_HEBREW_RIGHT', 'Side by side — Hebrew right'),
  sideHebrewLeft('SIDE_HEBREW_LEFT', 'Side by side — Hebrew left');

  const TranslationLayout(this.key, this.displayName);

  final String key;
  final String displayName;

  static TranslationLayout fromKey(String? key) {
    for (final layout in values) {
      if (layout.key == key) return layout;
    }
    return TranslationLayout.below;
  }
}

enum HebrewFont {
  shofar('SHOFAR', 'Shofar'),
  keterYg('KETER_YG', 'Keter YG'),
  taameyD('TAAMEY_D', 'Taamey D'),
  taameyDavidClm('TAAMEY_DAVID_CLM', 'Taamey David CLM'),
  system('SYSTEM', 'System default');

  const HebrewFont(this.key, this.displayName);

  final String key;
  final String displayName;

  static HebrewFont fromKey(String? key) {
    for (final font in values) {
      if (font.key == key) return font;
    }
    return HebrewFont.shofar;
  }
}

enum TimeFormatMode {
  system('SYSTEM', 'System default'),
  hour24('24H', '24-hour'),
  hour12('12H', '12-hour');

  const TimeFormatMode(this.key, this.displayName);

  final String key;
  final String displayName;

  static TimeFormatMode fromKey(String? key) {
    for (final mode in values) {
      if (mode.key == key) return mode;
    }
    return TimeFormatMode.system;
  }
}
