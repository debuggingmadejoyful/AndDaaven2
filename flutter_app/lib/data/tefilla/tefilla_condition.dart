enum TefillaCondition {
  yaalehVeyavo('YAALEH_VEYAVO', "Ya'aleh V'Yavo"),
  alHanissim('AL_HANISSIM', 'Al HaNissim'),
  alHanissimChanuka('AL_HANISSIM_CHANUKA', 'Al HaNissim — Chanuka'),
  alHanissimPurim('AL_HANISSIM_PURIM', 'Al HaNissim — Purim'),
  mashivHaruach('MASHIV_HARUACH', 'Mashiv HaRuach (winter)'),
  moridHatal('MORID_HATAL', 'Morid HaTal (summer)'),
  vtenTalUmatar('VTEN_TAL_UMATAR', "V'Ten Tal U'Matar (winter)"),
  vtenBracha('VTEN_BRACHA', "V'Ten Bracha (summer)"),
  tachanun('TACHANUN', 'Tachanun'),
  vehuRachum('VEHU_RACHUM', "V'Hu Rachum (Mon/Thu Tachanun)"),
  avinuMalkenu('AVINU_MALKENU', 'Avinu Malkenu'),
  aseretYemeiTeshuva('ASERET_YEMEI_TESHUVA', 'Aseret Yemei Teshuva additions'),
  fastDay('FAST_DAY', 'Fast-day additions (Aneinu)'),
  hallel('HALLEL', 'Hallel'),
  roshChodesh('ROSH_CHODESH', 'Rosh Chodesh additions'),
  cholHamoed('CHOL_HAMOED', 'Chol HaMoed additions'),
  sukkot('SUKKOT', 'Sukkot additions'),
  omer('OMER', 'Sefirat HaOmer'),
  ledavid('LEDAVID', "L'David (Elul–Sukkot)");

  const TefillaCondition(this.key, this.displayName);

  final String key;
  final String displayName;

  static TefillaCondition? fromKey(String? key) {
    if (key == null) return null;
    for (final condition in values) {
      if (condition.key == key) return condition;
    }
    return null;
  }
}
