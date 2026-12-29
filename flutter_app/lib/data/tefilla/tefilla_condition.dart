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
  ledavid('LEDAVID', "L'David (Elul–Sukkot)"),
  tishaBeav('TISHA_BEAV', "Tisha B'Av (Nachem)"),
  cholHamoedPesach('CHOL_HAMOED_PESACH', 'Chol HaMoed Pesach'),
  fullHallel('FULL_HALLEL', 'Full Hallel additions'),
  motzaeiShabbat('MOTZAEI_SHABBAT', 'Motzaei Shabbat'),
  diasporaOnly('DIASPORA_ONLY', 'Diaspora additions'),
  shabbat('SHABBAT', 'Shabbat additions'),
  yomTov('YOM_TOV', 'Yom Tov additions'),
  mizmorLetoda('MIZMOR_LETODA', "Mizmor L'Toda"),
  lamnatzeach('LAMNATZEACH', 'Lamnatzeach (Psalm 20)'),
  magdil('MAGDIL', 'Magdil (weekday)'),
  migdol('MIGDOL', 'Migdol (Shabbat, Yom Tov, Rosh Chodesh, Motzaei Shabbat)'),
  stateOfIsrael('STATE_OF_ISRAEL', 'State of Israel & IDF (Birkat HaMazon)'),
  torahReading('TORAH_READING', 'Torah reading (Shacharit)');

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
