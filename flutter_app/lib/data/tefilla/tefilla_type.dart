enum TefillaType {
  shacharit('SHACHARIT', 'Shacharit', 'שחרית'),
  mincha('MINCHA', 'Mincha', 'מנחה'),
  maariv('MAARIV', 'Maariv', 'מעריב'),
  berachot('BERACHOT', "B'rachot", 'ברכות'),
  kiddushLevana('KIDDUSH_LEVANA', 'Kiddush Levana', 'קידוש לבנה'),
  chanukka('CHANUKKA', 'Chanuka', 'חנוכה'),
  esther('ESTHER', 'Esther', 'אסתר');

  const TefillaType(this.key, this.englishName, this.hebrewName);

  final String key;
  final String englishName;
  final String hebrewName;

  static TefillaType? fromKey(String? key) {
    if (key == null) return null;
    for (final type in values) {
      if (type.key == key) return type;
    }
    return null;
  }
}
