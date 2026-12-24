import 'civil_time.dart';

class Calendar {
  static const int DATE = 5;
}

class JewishDate {
  JewishDate() {
    final now = DateTime.now();
    setGregorianDate(now.year, now.month, now.day);
  }

  JewishDate.fromDateTime(DateTime dateTime) {
    setGregorianDate(dateTime.year, dateTime.month, dateTime.day);
  }

  JewishDate.fromCivilDate(CivilDate date) {
    setGregorianDate(date.year, date.month, date.day);
  }

  JewishDate.initDate(int jewishYear, int jewishMonth, int jewishDayOfMonth) {
    setJewishDate(jewishYear, jewishMonth, jewishDayOfMonth);
  }

  static const int NISSAN = 1;
  static const int IYAR = 2;
  static const int SIVAN = 3;
  static const int TAMMUZ = 4;
  static const int AV = 5;
  static const int ELUL = 6;
  static const int TISHREI = 7;
  static const int CHESHVAN = 8;
  static const int KISLEV = 9;
  static const int TEVES = 10;
  static const int SHEVAT = 11;
  static const int ADAR = 12;
  static const int ADAR_II = 13;

  static const int sunday = 1;
  static const int monday = 2;
  static const int tuesday = 3;
  static const int wednesday = 4;
  static const int thursday = 5;
  static const int friday = 6;
  static const int saturday = 7;

  static const int CHASERIM = 0;
  static const int KESIDRAN = 1;
  static const int SHELAIMIM = 2;

  static const int _hebrewEpochRd = -1373428;

  late int _jewishYear;
  late int _jewishMonth;
  late int _jewishDay;
  late int _gregorianYear;
  late int _gregorianMonth;
  late int _gregorianDay;
  late int _dayOfWeek;
  late int _absDate;

  int get gregorianAbsDate => _absDate;

  int getJewishYear() => _jewishYear;

  int getJewishMonth() => _jewishMonth;

  int getJewishDayOfMonth() => _jewishDay;

  int getGregorianYear() => _gregorianYear;

  int getGregorianMonth() => _gregorianMonth;

  int getGregorianDayOfMonth() => _gregorianDay;

  int getDayOfWeek() => _dayOfWeek;

  static bool isGregorianLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);

  static int civilDateToRd(CivilDate date) {
    final y = date.year - 1;
    return 365 * y +
        y ~/ 4 -
        y ~/ 100 +
        y ~/ 400 +
        (367 * date.month - 362) ~/ 12 +
        (date.month <= 2 ? 0 : (isGregorianLeapYear(date.year) ? -1 : -2)) +
        date.day;
  }

  static CivilDate rdToCivilDate(int rd) {
    final d0 = rd - 1;
    final n400 = d0 ~/ 146097;
    final d1 = d0 % 146097;
    final n100 = d1 ~/ 36524;
    final d2 = d1 % 36524;
    final n4 = d2 ~/ 1461;
    final d3 = d2 % 1461;
    final n1 = d3 ~/ 365;
    var year = 400 * n400 + 100 * n100 + 4 * n4 + n1;
    if (n100 != 4 && n1 != 4) {
      year += 1;
    }
    final jan1 = civilDateToRd(CivilDate(year, 1, 1));
    final priorDays = rd - jan1;
    final mar1 = civilDateToRd(CivilDate(year, 3, 1));
    final correction = rd < mar1 ? 0 : (isGregorianLeapYear(year) ? 1 : 2);
    final month = (12 * (priorDays + correction) + 373) ~/ 367;
    final firstOfMonth = civilDateToRd(CivilDate(year, month, 1));
    final day = rd - firstOfMonth + 1;
    return CivilDate(year, month, day);
  }

  static bool isLeapYear(int year) => ((7 * year + 1) % 19) < 7;

  bool isJewishLeapYear() => isLeapYear(_jewishYear);

  static int jewishCalendarElapsedDays(int year) {
    final months = (235 * year - 234) ~/ 19;
    final parts = 204 + 793 * (months % 1080);
    final hours = 5 + 12 * months + 793 * (months ~/ 1080) + parts ~/ 1080;
    final day = 1 + 29 * months + hours ~/ 24;
    final conjunctionParts = 1080 * (hours % 24) + parts % 1080;
    var alternativeDay = day;
    if (conjunctionParts >= 19440 ||
        ((day % 7) == 2 && conjunctionParts >= 9924 && !isLeapYear(year)) ||
        ((day % 7) == 1 && conjunctionParts >= 16789 && isLeapYear(year - 1))) {
      alternativeDay += 1;
    }
    final dow = alternativeDay % 7;
    if (dow == 0 || dow == 3 || dow == 5) {
      alternativeDay += 1;
    }
    return alternativeDay;
  }

  static int daysInJewishYear(int year) =>
      jewishCalendarElapsedDays(year + 1) - jewishCalendarElapsedDays(year);

  int getDaysInJewishYear() => daysInJewishYear(_jewishYear);

  static bool isCheshvanLongForYear(int year) => daysInJewishYear(year) % 10 == 5;

  bool isCheshvanLong() => isCheshvanLongForYear(_jewishYear);

  static bool isKislevShortForYear(int year) => daysInJewishYear(year) % 10 == 3;

  bool isKislevShort() => isKislevShortForYear(_jewishYear);

  static int getCheshvanKislevKviahForYear(int year) {
    if (isCheshvanLongForYear(year) && !isKislevShortForYear(year)) return SHELAIMIM;
    if (!isCheshvanLongForYear(year) && isKislevShortForYear(year)) return CHASERIM;
    return KESIDRAN;
  }

  int getCheshvanKislevKviah() => getCheshvanKislevKviahForYear(_jewishYear);

  static int daysInJewishMonth(int year, int month) {
    if (month == IYAR || month == TAMMUZ || month == ELUL || month == TEVES || month == ADAR_II) {
      return 29;
    }
    if (month == ADAR && !isLeapYear(year)) return 29;
    if (month == CHESHVAN && !isCheshvanLongForYear(year)) return 29;
    if (month == KISLEV && isKislevShortForYear(year)) return 29;
    return 30;
  }

  int getDaysInJewishMonth([int? month]) =>
      daysInJewishMonth(_jewishYear, month ?? _jewishMonth);

  static int hebrewToRd(int year, int month, int day) {
    var days = jewishCalendarElapsedDays(year);
    if (month < TISHREI) {
      final lastMonth = isLeapYear(year) ? ADAR_II : ADAR;
      for (var m = TISHREI; m <= lastMonth; m++) {
        days += daysInJewishMonth(year, m);
      }
      for (var m = NISSAN; m < month; m++) {
        days += daysInJewishMonth(year, m);
      }
    } else {
      for (var m = TISHREI; m < month; m++) {
        days += daysInJewishMonth(year, m);
      }
    }
    return _hebrewEpochRd + days + (day - 1);
  }

  static (int year, int month, int day) rdToHebrew(int rd) {
    final approx = ((rd - _hebrewEpochRd - 1) * 98496) ~/ 35975351;
    var year = approx + 1;
    while (_hebrewEpochRd + jewishCalendarElapsedDays(year + 1) <= rd) {
      year += 1;
    }
    while (_hebrewEpochRd + jewishCalendarElapsedDays(year) > rd) {
      year -= 1;
    }
    final firstNissan = hebrewToRd(year, NISSAN, 1);
    var month = rd < firstNissan ? TISHREI : NISSAN;
    while (rd > hebrewToRd(year, month, daysInJewishMonth(year, month))) {
      month += 1;
    }
    final day = rd - hebrewToRd(year, month, 1) + 1;
    return (year, month, day);
  }

  int getDaysSinceStartOfJewishYear([int? year, int? month, int? day]) {
    final y = year ?? _jewishYear;
    final m = month ?? _jewishMonth;
    final d = day ?? _jewishDay;
    return hebrewToRd(y, m, d) - (_hebrewEpochRd + jewishCalendarElapsedDays(y)) + 1;
  }

  void _setAbsDate(int rd) {
    _absDate = rd;
    final civil = rdToCivilDate(rd);
    _gregorianYear = civil.year;
    _gregorianMonth = civil.month;
    _gregorianDay = civil.day;
    final hebrew = rdToHebrew(rd);
    _jewishYear = hebrew.$1;
    _jewishMonth = hebrew.$2;
    _jewishDay = hebrew.$3;
    _dayOfWeek = (rd % 7) + 1;
  }

  void setGregorianDate(int year, int month, int day) {
    _setAbsDate(civilDateToRd(CivilDate(year, month, day)));
  }

  void setJewishDate(int year, int month, int dayOfMonth) {
    _setAbsDate(hebrewToRd(year, month, dayOfMonth));
  }

  void forward([int field = Calendar.DATE, int amount = 1]) {
    if (field == Calendar.DATE) {
      _setAbsDate(_absDate + amount);
    }
  }

  void back([int field = Calendar.DATE, int amount = 1]) {
    forward(field, -amount);
  }

  JewishDate clone() => JewishDate.fromCivilDate(CivilDate(_gregorianYear, _gregorianMonth, _gregorianDay));
}

class JewishCalendar extends JewishDate {
  JewishCalendar({this.inIsrael = false}) : super();

  JewishCalendar.fromDateTime(super.dateTime, {this.inIsrael = false}) : super.fromDateTime();

  JewishCalendar.fromCivilDate(super.date, {this.inIsrael = false}) : super.fromCivilDate();

  JewishCalendar.initDate(
    super.jewishYear,
    super.jewishMonth,
    super.jewishDayOfMonth, {
    this.inIsrael = false,
  }) : super.initDate();

  static const int EREV_PESACH = 0;
  static const int PESACH = 1;
  static const int CHOL_HAMOED_PESACH = 2;
  static const int PESACH_SHENI = 3;
  static const int EREV_SHAVUOS = 4;
  static const int SHAVUOS = 5;
  static const int SEVENTEEN_OF_TAMMUZ = 6;
  static const int TISHA_BEAV = 7;
  static const int TU_BEAV = 8;
  static const int EREV_ROSH_HASHANA = 9;
  static const int ROSH_HASHANA = 10;
  static const int FAST_OF_GEDALYAH = 11;
  static const int YOM_KIPPUR = 12;
  static const int EREV_SUCCOS = 13;
  static const int SUCCOS = 14;
  static const int CHOL_HAMOED_SUCCOS = 15;
  static const int HOSHANA_RABBA = 16;
  static const int SHEMINI_ATZERES = 17;
  static const int SIMCHAS_TORAH = 18;
  static const int EREV_CHANUKAH = 19;
  static const int CHANUKAH = 20;
  static const int TENTH_OF_TEVES = 21;
  static const int TU_BESHVAT = 22;
  static const int FAST_OF_ESTHER = 23;
  static const int PURIM = 24;
  static const int SHUSHAN_PURIM = 25;
  static const int PURIM_KATAN = 26;
  static const int ROSH_CHODESH = 27;
  static const int YOM_HASHOAH = 28;
  static const int YOM_HAZIKARON = 29;
  static const int YOM_HAATZMAUT = 30;
  static const int YOM_YERUSHALAYIM = 31;
  static const int SHUSHAN_PURIM_KATAN = 32;
  static const int LAG_BAOMER = 33;

  bool inIsrael;
  bool _useModernHolidays = false;

  bool isUseModernHolidays() => _useModernHolidays;

  void setUseModernHolidays(bool useModernHolidays) {
    _useModernHolidays = useModernHolidays;
  }

  @override
  JewishCalendar clone() =>
      JewishCalendar.fromCivilDate(CivilDate(getGregorianYear(), getGregorianMonth(), getGregorianDayOfMonth()),
          inIsrael: inIsrael)
        ..setUseModernHolidays(_useModernHolidays);

  int getYomTovIndex() {
    final day = getJewishDayOfMonth();
    final dayOfWeek = getDayOfWeek();

    switch (getJewishMonth()) {
      case JewishDate.NISSAN:
        if (day == 14) return EREV_PESACH;
        if (day == 15 || day == 21 || (!inIsrael && (day == 16 || day == 22))) return PESACH;
        if (day >= 17 && day <= 20 || (inIsrael && day == 16)) return CHOL_HAMOED_PESACH;
        if (_useModernHolidays &&
            ((day == 26 && dayOfWeek == JewishDate.thursday) ||
                (day == 28 && dayOfWeek == JewishDate.monday) ||
                (day == 27 && dayOfWeek != JewishDate.sunday && dayOfWeek != JewishDate.friday))) {
          return YOM_HASHOAH;
        }
      case JewishDate.IYAR:
        if (_useModernHolidays &&
            ((day == 4 && dayOfWeek == JewishDate.tuesday) ||
                ((day == 3 || day == 2) && dayOfWeek == JewishDate.wednesday) ||
                (day == 5 && dayOfWeek == JewishDate.monday))) {
          return YOM_HAZIKARON;
        }
        if (_useModernHolidays &&
            ((day == 5 && dayOfWeek == JewishDate.wednesday) ||
                ((day == 4 || day == 3) && dayOfWeek == JewishDate.thursday) ||
                (day == 6 && dayOfWeek == JewishDate.tuesday))) {
          return YOM_HAATZMAUT;
        }
        if (day == 14) return PESACH_SHENI;
        if (day == 18) return LAG_BAOMER;
        if (_useModernHolidays && day == 28) return YOM_YERUSHALAYIM;
      case JewishDate.SIVAN:
        if (day == 5) return EREV_SHAVUOS;
        if (day == 6 || (day == 7 && !inIsrael)) return SHAVUOS;
      case JewishDate.TAMMUZ:
        if ((day == 17 && dayOfWeek != JewishDate.saturday) || (day == 18 && dayOfWeek == JewishDate.sunday)) {
          return SEVENTEEN_OF_TAMMUZ;
        }
      case JewishDate.AV:
        if ((day == 9 && dayOfWeek != JewishDate.saturday) || (day == 10 && dayOfWeek == JewishDate.sunday)) {
          return TISHA_BEAV;
        }
        if (day == 15) return TU_BEAV;
      case JewishDate.ELUL:
        if (day == 29) return EREV_ROSH_HASHANA;
      case JewishDate.TISHREI:
        if (day == 1 || day == 2) return ROSH_HASHANA;
        if ((day == 3 && dayOfWeek != JewishDate.saturday) || (day == 4 && dayOfWeek == JewishDate.sunday)) {
          return FAST_OF_GEDALYAH;
        }
        if (day == 9) return -1;
        if (day == 10) return YOM_KIPPUR;
        if (day == 14) return EREV_SUCCOS;
        if (day == 15 || (day == 16 && !inIsrael)) return SUCCOS;
        if ((day >= 17 && day <= 20) || (inIsrael && day == 16)) return CHOL_HAMOED_SUCCOS;
        if (day == 21) return HOSHANA_RABBA;
        if (day == 22) return SHEMINI_ATZERES;
        if (day == 23 && !inIsrael) return SIMCHAS_TORAH;
      case JewishDate.KISLEV:
        if (day == 24) return EREV_CHANUKAH;
        if (day >= 25) return CHANUKAH;
      case JewishDate.TEVES:
        if (day == 1 || day == 2 || (day == 3 && isKislevShort())) return CHANUKAH;
        if (day == 10) return TENTH_OF_TEVES;
      case JewishDate.SHEVAT:
        if (day == 15) return TU_BESHVAT;
      case JewishDate.ADAR:
        if (!isJewishLeapYear()) {
          if (((day == 11 || day == 12) && dayOfWeek == JewishDate.thursday) ||
              (day == 13 && !(dayOfWeek == JewishDate.friday || dayOfWeek == JewishDate.saturday))) {
            return FAST_OF_ESTHER;
          }
          if (day == 14) return PURIM;
          if (day == 15) return SHUSHAN_PURIM;
        } else {
          if (day == 14) return PURIM_KATAN;
          if (day == 15) return SHUSHAN_PURIM_KATAN;
        }
      case JewishDate.ADAR_II:
        if (((day == 11 || day == 12) && dayOfWeek == JewishDate.thursday) ||
            (day == 13 && !(dayOfWeek == JewishDate.friday || dayOfWeek == JewishDate.saturday))) {
          return FAST_OF_ESTHER;
        }
        if (day == 14) return PURIM;
        if (day == 15) return SHUSHAN_PURIM;
    }
    return -1;
  }

  bool isYomTov() {
    final index = getYomTovIndex();
    if ((isErevYomTov() && (index != HOSHANA_RABBA && !(index == CHOL_HAMOED_PESACH && getJewishDayOfMonth() == 20))) ||
        (isTaanis() && index != YOM_KIPPUR)) {
      return false;
    }
    return index != -1;
  }

  bool isYomTovAssurBemelacha() {
    final index = getYomTovIndex();
    return index == PESACH ||
        index == SHAVUOS ||
        index == SUCCOS ||
        index == SHEMINI_ATZERES ||
        index == SIMCHAS_TORAH ||
        index == ROSH_HASHANA ||
        index == YOM_KIPPUR;
  }

  bool isErevYomTov() {
    final index = getYomTovIndex();
    return index == EREV_PESACH ||
        index == EREV_SHAVUOS ||
        index == EREV_ROSH_HASHANA ||
        (getJewishMonth() == JewishDate.TISHREI && getJewishDayOfMonth() == 9) ||
        index == EREV_SUCCOS ||
        index == HOSHANA_RABBA ||
        (index == CHOL_HAMOED_PESACH && getJewishDayOfMonth() == 20);
  }

  bool isErevYomTovSheni() =>
      (getJewishMonth() == JewishDate.TISHREI && getJewishDayOfMonth() == 1) ||
      (!inIsrael &&
          ((getJewishMonth() == JewishDate.NISSAN && (getJewishDayOfMonth() == 15 || getJewishDayOfMonth() == 21)) ||
              (getJewishMonth() == JewishDate.TISHREI &&
                  (getJewishDayOfMonth() == 15 || getJewishDayOfMonth() == 22)) ||
              (getJewishMonth() == JewishDate.SIVAN && getJewishDayOfMonth() == 6)));

  bool isCholHamoed() => isCholHamoedPesach() || isCholHamoedSuccos();

  bool isCholHamoedPesach() => getYomTovIndex() == CHOL_HAMOED_PESACH;

  bool isCholHamoedSuccos() {
    final index = getYomTovIndex();
    return index == CHOL_HAMOED_SUCCOS || index == HOSHANA_RABBA;
  }

  bool isTaanis() {
    final index = getYomTovIndex();
    return index == SEVENTEEN_OF_TAMMUZ ||
        index == TISHA_BEAV ||
        index == YOM_KIPPUR ||
        index == FAST_OF_GEDALYAH ||
        index == TENTH_OF_TEVES ||
        index == FAST_OF_ESTHER;
  }

  bool isRoshChodesh() =>
      (getJewishDayOfMonth() == 1 && getJewishMonth() != JewishDate.TISHREI) || getJewishDayOfMonth() == 30;

  bool isErevRoshChodesh() => getJewishDayOfMonth() == 29 && getJewishMonth() != JewishDate.ELUL;

  bool isChanukah() => getYomTovIndex() == CHANUKAH;

  int getDayOfChanukah() {
    final day = getJewishDayOfMonth();
    if (!isChanukah()) return -1;
    if (getJewishMonth() == JewishDate.KISLEV) return day - 24;
    return isKislevShort() ? day + 5 : day + 6;
  }

  bool isIsruChag() => false;

  bool isPurim() {
    final index = getYomTovIndex();
    return index == PURIM || index == SHUSHAN_PURIM;
  }

  int getDayOfOmer() {
    final month = getJewishMonth();
    final day = getJewishDayOfMonth();
    if (month == JewishDate.NISSAN && day >= 16) return day - 15;
    if (month == JewishDate.IYAR) return day + 15;
    if (month == JewishDate.SIVAN && day <= 5) return day + 44;
    return -1;
  }

  int getTekufasTishreiElapsedDays() {
    final days = JewishDate.jewishCalendarElapsedDays(getJewishYear()) +
        (getDaysSinceStartOfJewishYear() - 1) +
        0.5;
    final solar = (getJewishYear() - 1) * 365.25;
    return (days - solar).floor();
  }

  static const List<String> _parshiyot = [
    'Bereshis',
    'Noach',
    'Lech Lecha',
    'Vayera',
    'Chayei Sara',
    'Toldos',
    'Vayetzei',
    'Vayishlach',
    'Vayeshev',
    'Miketz',
    'Vayigash',
    'Vayechi',
    'Shemos',
    'Vaera',
    'Bo',
    'Beshalach',
    'Yisro',
    'Mishpatim',
    'Terumah',
    'Tetzaveh',
    'Ki Sisa',
    'Vayakhel',
    'Pekudei',
    'Vayikra',
    'Tzav',
    'Shmini',
    'Tazria',
    'Metzora',
    'Achrei Mos',
    'Kedoshim',
    'Emor',
    'Behar',
    'Bechukosai',
    'Bamidbar',
    'Nasso',
    "Beha'aloscha",
    "Sh'lach",
    'Korach',
    'Chukas',
    'Balak',
    'Pinchas',
    'Matos',
    'Masei',
    'Devarim',
    'Vaeschanan',
    'Eikev',
    "Re'eh",
    'Shoftim',
    'Ki Seitzei',
    'Ki Savo',
    'Nitzavim',
    'Vayeilech',
    "Ha'Azinu",
  ];

  String getParshaName() {
    if (getDayOfWeek() != JewishDate.saturday) return '';
    final year = getJewishYear();
    final abs = gregorianAbsDate;
    final rh = JewishDate.hebrewToRd(year, JewishDate.TISHREI, 1);
    final rhDow = rh % 7;

    if (rhDow == 1 || rhDow == 2) {
      final s1 = rh + (6 - rhDow);
      if (abs == s1) return _parshiyot[51];
      if (abs == s1 + 7) return _parshiyot[52];
    } else {
      final s1 = rh + (rhDow == 4 ? 2 : 7);
      if (abs == s1) return _parshiyot[52];
    }

    final d24 = rh + 23;
    final bereshisSat = d24 + ((6 - (d24 % 7)) % 7);
    if (abs < bereshisSat) return '';

    final nextRh = JewishDate.hebrewToRd(year + 1, JewishDate.TISHREI, 1);
    final pesachStart = JewishDate.hebrewToRd(year, JewishDate.NISSAN, 15);
    final pesachEnd = pesachStart + (inIsrael ? 6 : 7);
    final shavuotStart = JewishDate.hebrewToRd(year, JewishDate.SIVAN, 6);
    final shavuotEnd = shavuotStart + (inIsrael ? 0 : 1);

    if ((abs >= pesachStart && abs <= pesachEnd) || (abs >= shavuotStart && abs <= shavuotEnd)) {
      return '';
    }

    final regularSats = <int>[];
    for (var s = bereshisSat; s < nextRh; s += 7) {
      if (!((s >= pesachStart && s <= pesachEnd) || (s >= shavuotStart && s <= shavuotEnd))) {
        regularSats.add(s);
      }
    }

    final leap = JewishDate.isLeapYear(year);
    final diy = JewishDate.daysInJewishYear(year);
    final pesachDow = pesachStart % 7;
    final nextRhDow = nextRh % 7;

    final doubleVp = !leap && !(rhDow == 4 && diy == 355);
    final doubleTm = !leap;
    final doubleAk = !leap;
    final doubleBb = !leap && !(inIsrael && rhDow == 4 && diy == 354);
    final doubleCb = !inIsrael && pesachDow == 4;
    final doubleNv = nextRhDow == 4 || nextRhDow == 6;

    final doubleCount = (doubleVp ? 1 : 0) +
        (doubleTm ? 1 : 0) +
        (doubleAk ? 1 : 0) +
        (doubleBb ? 1 : 0) +
        (doubleCb ? 1 : 0) +
        (doubleNv ? 1 : 0);
    final neededWithoutMm = 52 - (doubleNv ? 0 : 1) - doubleCount;
    final doubleMm = regularSats.length < neededWithoutMm;

    var idx = 0;
    for (final sat in regularSats) {
      final isDoubled = switch (idx) {
        21 => doubleVp,
        26 => doubleTm,
        28 => doubleAk,
        31 => doubleBb,
        38 => doubleCb,
        41 => doubleMm,
        50 => doubleNv,
        _ => false,
      };
      if (sat == abs) {
        return isDoubled ? '${_parshiyot[idx]} ${_parshiyot[idx + 1]}' : _parshiyot[idx];
      }
      idx += isDoubled ? 2 : 1;
    }
    return '';
  }
}

class HebrewDateFormatter {
  static const String _geresh = '\u05f3';
  static const String _gershayim = '\u05f4';

  static const List<String> _defaultEnglishMonths = [
    'Nissan',
    'Iyar',
    'Sivan',
    'Tammuz',
    'Av',
    'Elul',
    'Tishrei',
    'Cheshvan',
    'Kislev',
    'Teves',
    'Shevat',
    'Adar',
    'Adar II',
    'Adar I',
  ];

  static const List<String> _defaultHebrewMonths = [
    'ניסן',
    'אייר',
    'סיון',
    'תמוז',
    'אב',
    'אלול',
    'תשרי',
    'חשון',
    'כסלו',
    'טבת',
    'שבט',
    'אדר',
    'אדר ב',
    'אדר א',
  ];

  bool hebrewFormat = false;
  bool useLongHebrewYears = false;
  bool useGershGershayim = true;
  List<String> hebrewMonths = List.of(_defaultHebrewMonths);
  List<String> transliteratedMonths = List.of(_defaultEnglishMonths);

  String format(JewishDate jewishDate) {
    if (hebrewFormat) {
      return '${formatHebrewNumber(jewishDate.getJewishDayOfMonth())} '
          '${formatMonth(jewishDate)} '
          '${formatHebrewNumber(jewishDate.getJewishYear())}';
    }
    return '${jewishDate.getJewishDayOfMonth()} ${formatMonth(jewishDate)} ${jewishDate.getJewishYear()}';
  }

  String formatMonth(JewishDate jewishDate) {
    final month = jewishDate.getJewishMonth();
    final isLeap = jewishDate.isJewishLeapYear();
    final list = hebrewFormat ? hebrewMonths : transliteratedMonths;
    if (isLeap && month == JewishDate.ADAR) {
      return list[13] + (hebrewFormat && useGershGershayim ? _geresh : '');
    }
    if (isLeap && month == JewishDate.ADAR_II) {
      return list[12] + (hebrewFormat && useGershGershayim ? _geresh : '');
    }
    return list[month - 1];
  }

  String formatOmer(JewishCalendar jewishCalendar) {
    final omer = jewishCalendar.getDayOfOmer();
    if (omer == -1) return '';
    if (hebrewFormat) {
      return '${formatHebrewNumber(omer)} בעומר';
    }
    return omer == 1 ? '1 day in the Omer' : '$omer days in the Omer';
  }

  String formatParsha(JewishCalendar jewishCalendar) => jewishCalendar.getParshaName();

  String formatHebrewNumber(int number) {
    if (number < 0) {
      throw ArgumentError('negative numbers cannot be formatted');
    }
    if (number == 0) return 'אפס';

    final buffer = StringBuffer();
    var num = number;
    final thousands = num ~/ 1000;
    num %= 1000;

    if (thousands > 0 && useLongHebrewYears) {
      buffer.write(_ones(thousands));
      if (useGershGershayim) buffer.write(_geresh);
    }

    while (num >= 400) {
      buffer.write('ת');
      num -= 400;
    }
    final hundreds = num ~/ 100;
    if (hundreds > 0) {
      buffer.write(const ['', 'ק', 'ר', 'ש'][hundreds]);
      num %= 100;
    }

    if (num == 15) {
      buffer.write('טו');
    } else if (num == 16) {
      buffer.write('טז');
    } else {
      final tens = num ~/ 10;
      if (tens > 0) {
        buffer.write(const ['', 'י', 'כ', 'ל', 'מ', 'נ', 'ס', 'ע', 'פ', 'צ'][tens]);
      }
      final ones = num % 10;
      if (ones > 0) {
        buffer.write(_ones(ones));
      }
    }

    final raw = buffer.toString();
    if (!useGershGershayim || raw.isEmpty) return raw;
    if (raw.length == 1) return '$raw$_geresh';
    final split = raw.length - 1;
    return '${raw.substring(0, split)}$_gershayim${raw.substring(split)}';
  }

  static String _ones(int n) => const ['', 'א', 'ב', 'ג', 'ד', 'ה', 'ו', 'ז', 'ח', 'ט'][n];
}

class TefilaRules {
  bool isTachanunRecitedShacharis(JewishCalendar jewishCalendar) {
    final day = jewishCalendar.getJewishDayOfMonth();
    final month = jewishCalendar.getJewishMonth();
    final dayOfWeek = jewishCalendar.getDayOfWeek();
    final yomTovIndex = jewishCalendar.getYomTovIndex();

    if (dayOfWeek == JewishDate.saturday) return false;
    if (jewishCalendar.isRoshChodesh()) return false;
    if (month == JewishDate.NISSAN) return false;
    if (month == JewishDate.SIVAN && day <= 12) return false;
    if (month == JewishDate.TISHREI && day >= 9 && (day <= 23 || (!jewishCalendar.inIsrael && day == 24))) {
      return false;
    }
    if (yomTovIndex == JewishCalendar.YOM_KIPPUR ||
        yomTovIndex == JewishCalendar.ROSH_HASHANA ||
        yomTovIndex == JewishCalendar.PESACH ||
        yomTovIndex == JewishCalendar.CHOL_HAMOED_PESACH ||
        yomTovIndex == JewishCalendar.SHAVUOS ||
        yomTovIndex == JewishCalendar.SUCCOS ||
        yomTovIndex == JewishCalendar.CHOL_HAMOED_SUCCOS ||
        yomTovIndex == JewishCalendar.HOSHANA_RABBA ||
        yomTovIndex == JewishCalendar.SHEMINI_ATZERES ||
        yomTovIndex == JewishCalendar.SIMCHAS_TORAH ||
        yomTovIndex == JewishCalendar.CHANUKAH ||
        yomTovIndex == JewishCalendar.PURIM ||
        yomTovIndex == JewishCalendar.SHUSHAN_PURIM ||
        yomTovIndex == JewishCalendar.PURIM_KATAN ||
        yomTovIndex == JewishCalendar.SHUSHAN_PURIM_KATAN ||
        yomTovIndex == JewishCalendar.TISHA_BEAV ||
        yomTovIndex == JewishCalendar.PESACH_SHENI ||
        yomTovIndex == JewishCalendar.LAG_BAOMER ||
        yomTovIndex == JewishCalendar.TU_BEAV ||
        yomTovIndex == JewishCalendar.TU_BESHVAT) {
      return false;
    }
    return true;
  }

  bool isTachanunRecitedMincha(JewishCalendar jewishCalendar) {
    if (!isTachanunRecitedShacharis(jewishCalendar)) return false;
    if (jewishCalendar.getDayOfWeek() == JewishDate.friday) return false;

    final tomorrow = jewishCalendar.clone()..forward(Calendar.DATE, 1);
    final tomorrowMonth = tomorrow.getJewishMonth();
    final tomorrowDay = tomorrow.getJewishDayOfMonth();
    if (tomorrowMonth == JewishDate.IYAR && tomorrowDay == 14) return true;
    if (tomorrowMonth == JewishDate.TISHREI && tomorrowDay == 9) return true;
    if (tomorrow.getDayOfWeek() == JewishDate.saturday) return false;
    if (!isTachanunRecitedShacharis(tomorrow)) return false;
    return true;
  }

  bool isHallelRecited(JewishCalendar jewishCalendar) {
    final month = jewishCalendar.getJewishMonth();
    final day = jewishCalendar.getJewishDayOfMonth();
    final yomTovIndex = jewishCalendar.getYomTovIndex();

    if (jewishCalendar.isRoshChodesh()) return true;
    if (jewishCalendar.isChanukah()) return true;
    if (yomTovIndex == JewishCalendar.PESACH ||
        yomTovIndex == JewishCalendar.CHOL_HAMOED_PESACH ||
        yomTovIndex == JewishCalendar.SHAVUOS ||
        yomTovIndex == JewishCalendar.SUCCOS ||
        yomTovIndex == JewishCalendar.CHOL_HAMOED_SUCCOS ||
        yomTovIndex == JewishCalendar.HOSHANA_RABBA ||
        yomTovIndex == JewishCalendar.SHEMINI_ATZERES ||
        yomTovIndex == JewishCalendar.SIMCHAS_TORAH) {
      return true;
    }
    return month == JewishDate.NISSAN && day >= 15 && day <= (jewishCalendar.inIsrael ? 21 : 22);
  }

  bool isHallelShalemRecited(JewishCalendar jewishCalendar) {
    final month = jewishCalendar.getJewishMonth();
    final day = jewishCalendar.getJewishDayOfMonth();
    final yomTovIndex = jewishCalendar.getYomTovIndex();

    if (jewishCalendar.isChanukah()) return true;
    if (yomTovIndex == JewishCalendar.SHAVUOS ||
        yomTovIndex == JewishCalendar.SUCCOS ||
        yomTovIndex == JewishCalendar.CHOL_HAMOED_SUCCOS ||
        yomTovIndex == JewishCalendar.HOSHANA_RABBA ||
        yomTovIndex == JewishCalendar.SHEMINI_ATZERES ||
        yomTovIndex == JewishCalendar.SIMCHAS_TORAH) {
      return true;
    }
    if (month == JewishDate.NISSAN) {
      return day == 15 || (!jewishCalendar.inIsrael && day == 16);
    }
    return false;
  }

  bool isMashivHaruachStartDate(JewishCalendar jewishCalendar) =>
      jewishCalendar.getJewishMonth() == JewishDate.TISHREI && jewishCalendar.getJewishDayOfMonth() == 22;

  bool isMashivHaruachEndDate(JewishCalendar jewishCalendar) =>
      jewishCalendar.getJewishMonth() == JewishDate.NISSAN && jewishCalendar.getJewishDayOfMonth() == 15;

  bool isMashivHaruachRecited(JewishCalendar jewishCalendar) {
    final month = jewishCalendar.getJewishMonth();
    final day = jewishCalendar.getJewishDayOfMonth();
    if (month == JewishDate.TISHREI) return day > 22;
    if (month == JewishDate.NISSAN) return day < 15;
    return month == JewishDate.CHESHVAN ||
        month == JewishDate.KISLEV ||
        month == JewishDate.TEVES ||
        month == JewishDate.SHEVAT ||
        month == JewishDate.ADAR ||
        month == JewishDate.ADAR_II;
  }

  bool isMoridHatalRecited(JewishCalendar jewishCalendar) => !isMashivHaruachRecited(jewishCalendar);

  bool isVeseinTalUmatarStartDate(JewishCalendar jewishCalendar) {
    if (jewishCalendar.inIsrael) {
      return jewishCalendar.getJewishMonth() == JewishDate.CHESHVAN && jewishCalendar.getJewishDayOfMonth() == 7;
    }
    final dayOfWeek = jewishCalendar.getDayOfWeek();
    if (dayOfWeek == JewishDate.saturday) return false;
    final elapsed = jewishCalendar.getTekufasTishreiElapsedDays();
    if (dayOfWeek == JewishDate.sunday) return elapsed == 48 || elapsed == 47;
    return elapsed == 47;
  }

  bool isVeseinTalUmatarRecited(JewishCalendar jewishCalendar) {
    final month = jewishCalendar.getJewishMonth();
    final day = jewishCalendar.getJewishDayOfMonth();
    if (month == JewishDate.NISSAN) return day < 15;
    if (month >= JewishDate.IYAR && month <= JewishDate.TISHREI) return false;
    if (jewishCalendar.inIsrael) {
      if (month == JewishDate.CHESHVAN) return day >= 7;
      return true;
    }
    return jewishCalendar.getTekufasTishreiElapsedDays() >= 47;
  }

  bool isVeseinBerachaRecited(JewishCalendar jewishCalendar) => !isVeseinTalUmatarRecited(jewishCalendar);
}
