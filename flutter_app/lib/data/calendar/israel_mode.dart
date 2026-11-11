enum IsraelMode {
  auto('AUTO', 'Automatic (from location)'),
  israel('ISRAEL', 'Israel'),
  diaspora('DIASPORA', 'Diaspora');

  const IsraelMode(this.key, this.displayName);

  final String key;
  final String displayName;

  static IsraelMode fromKey(String? key) {
    for (final mode in values) {
      if (mode.key == key) return mode;
    }
    return IsraelMode.auto;
  }
}
