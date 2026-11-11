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
