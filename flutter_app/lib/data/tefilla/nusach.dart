enum Nusach {
  ashkenaz('ashkenaz', 'Ashkenaz'),
  sefard('sefard', 'Sefard'),
  edotHamizrach('edot_hamizrach', 'Edot HaMizrach');

  const Nusach(this.id, this.displayName);

  final String id;
  final String displayName;

  static Nusach? fromId(String? id) {
    if (id == null) return null;
    for (final nusach in values) {
      if (nusach.id == id) return nusach;
    }
    return null;
  }
}
