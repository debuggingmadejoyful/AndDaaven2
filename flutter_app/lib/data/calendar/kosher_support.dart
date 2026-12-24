import 'civil_time.dart';
import 'davening_location.dart';
import 'hebrew_calendar.dart';

const List<String> kosherJavaHebrewMonths = [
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

HebrewDateFormatter hebrewFormatter() => HebrewDateFormatter()
  ..hebrewFormat = true
  ..hebrewMonths = List.of(kosherJavaHebrewMonths);

class KosherJavaJewishCalendar extends JewishCalendar {
  KosherJavaJewishCalendar.fromCivilDate(CivilDate date, {bool inIsrael = false})
      : super.fromDateTime(DateTime(date.year, date.month, date.day)) {
    this.inIsrael = inIsrael;
  }

  KosherJavaJewishCalendar.hebrew(super.jewishYear, super.jewishMonth, super.jewishDayOfMonth, {super.inIsrael})
      : super.initDate();

  static const int isruChagIndex = 100;

  CivilDate get gregorianDate => gregorianDateOf(this);

  @override
  KosherJavaJewishCalendar clone() =>
      KosherJavaJewishCalendar.fromCivilDate(gregorianDate, inIsrael: inIsrael)
        ..setUseModernHolidays(isUseModernHolidays());

  @override
  int getYomTovIndex() {
    final day = getJewishDayOfMonth();
    final dayOfWeek = getDayOfWeek();
    switch (getJewishMonth()) {
      case JewishDate.NISSAN:
        if ((day == 22 && inIsrael) || (day == 23 && !inIsrael)) return isruChagIndex;
      case JewishDate.SIVAN:
        if ((day == 7 && inIsrael) || (day == 8 && !inIsrael)) return isruChagIndex;
      case JewishDate.TAMMUZ:
        if ((day == 17 && dayOfWeek != JewishDate.saturday) || (day == 18 && dayOfWeek == JewishDate.sunday)) {
          return JewishCalendar.SEVENTEEN_OF_TAMMUZ;
        }
        return -1;
      case JewishDate.TISHREI:
        if ((day == 23 && inIsrael) || (day == 24 && !inIsrael)) return isruChagIndex;
    }
    return super.getYomTovIndex();
  }

  @override
  bool isIsruChag() => getYomTovIndex() == isruChagIndex;

  @override
  bool isYomTov() {
    final index = getYomTovIndex();
    if (isErevYomTov() && index != JewishCalendar.HOSHANA_RABBA) return false;
    if (isTaanis() && index != JewishCalendar.YOM_KIPPUR) return false;
    if (index == isruChagIndex) return false;
    return index != -1;
  }

  @override
  bool isCholHamoedSuccos() {
    final index = getYomTovIndex();
    return index == JewishCalendar.CHOL_HAMOED_SUCCOS || index == JewishCalendar.HOSHANA_RABBA;
  }

  @override
  bool isCholHamoed() => isCholHamoedPesach() || isCholHamoedSuccos();

  bool isPesach() {
    final index = getYomTovIndex();
    return index == JewishCalendar.PESACH || index == JewishCalendar.CHOL_HAMOED_PESACH;
  }

  bool isShavuos() => getYomTovIndex() == JewishCalendar.SHAVUOS;

  bool isRoshHashana() => getYomTovIndex() == JewishCalendar.ROSH_HASHANA;

  bool isYomKippur() => getYomTovIndex() == JewishCalendar.YOM_KIPPUR;

  bool isSuccos() {
    final index = getYomTovIndex();
    return index == JewishCalendar.SUCCOS ||
        index == JewishCalendar.CHOL_HAMOED_SUCCOS ||
        index == JewishCalendar.HOSHANA_RABBA;
  }

  bool isShminiAtzeres() => getYomTovIndex() == JewishCalendar.SHEMINI_ATZERES;

  bool isSimchasTorah() => getYomTovIndex() == JewishCalendar.SIMCHAS_TORAH;

  @override
  bool isPurim() => getYomTovIndex() == JewishCalendar.PURIM;
}

KosherJavaJewishCalendar jewishCalendarFor(CivilDate date, {bool inIsrael = false}) =>
    KosherJavaJewishCalendar.fromCivilDate(date, inIsrael: inIsrael);

CivilDate gregorianDateOf(JewishDate jewishDate) => CivilDate(
      jewishDate.getGregorianYear(),
      jewishDate.getGregorianMonth(),
      jewishDate.getGregorianDayOfMonth(),
    );

CivilDate gregorianDateOfHebrew(int jewishYear, int jewishMonth, int jewishDay) =>
    gregorianDateOf(JewishCalendar.initDate(jewishYear, jewishMonth, jewishDay));

bool isJerusalemLocation(DaveningLocation? location) =>
    location != null &&
    (location.latitude - 31.778).abs() <= 0.15 &&
    (location.longitude - 35.235).abs() <= 0.15;
