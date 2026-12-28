enum Nusach {
  ashkenaz('ashkenaz', 'Ashkenaz'),
  sefard('sefard', 'Sefard'),
  edotHamizrach('edot_hamizrach', 'Edot HaMizrach');

  const Nusach(this.id, this.displayName);

  final String id;
  final String displayName;

  bool get usesTefillaTerm => this == Nusach.edotHamizrach;

  String get todaysPrayerLabel => usesTefillaTerm ? "Today's tefilla" : "Today's davening";

  String get prayerLocationLabel => usesTefillaTerm ? 'Tefilla location' : 'Davening location';

  String get overridesLabel => usesTefillaTerm ? 'Tefilla overrides' : 'Davening overrides';

  String get keepScreenOnLabel =>
      usesTefillaTerm ? 'Keep screen on during tefilla' : 'Keep screen on while davening';

  static Nusach? fromId(String? id) {
    if (id == null) return null;
    for (final nusach in values) {
      if (nusach.id == id) return nusach;
    }
    return null;
  }
}
