import 'package:davening/data/calendar/city_preset.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/hebrew_calendar.dart';
import 'package:davening/data/calendar/israel_mode.dart';
import 'package:davening/data/calendar/jewish_date_provider.dart';
import 'package:davening/data/calendar/kosher_support.dart';
import 'package:davening/data/calendar/zmanim_calculator.dart';
import 'package:davening/data/liturgy/liturgy_engine.dart';
import 'package:davening/data/liturgy/liturgy_summary.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:flutter_test/flutter_test.dart';

LiturgicalDay dayForHebrew(
  int year,
  int month,
  int day, {
  IsraelMode mode = IsraelMode.israel,
  bool inJerusalem = true,
}) {
  final civil = gregorianDateOfHebrew(year, month, day);
  final location = (inJerusalem ? CityPreset.jerusalem : CityPreset.newYork).toLocation();
  final instant = instantAt(civil, location.timeZone, 10, 0);
  return JewishDateProvider.liturgicalDay(instant, location, mode, location.timeZone);
}

void main() {
  test('liturgicalBadges shows concise badges on Rosh Chodesh', () {
    final shabbatRoshChodesh = dayForHebrew(5786, JewishDate.IYAR, 1);
    const settings = LiturgySettings();
    final shacharitShabbat = LiturgyEngine.evaluateDay(
      TefillaType.shacharit,
      shabbatRoshChodesh,
      settings,
      nusach: Nusach.ashkenaz,
    );
    final minchaShabbat = LiturgyEngine.evaluateDay(
      TefillaType.mincha,
      shabbatRoshChodesh,
      settings,
      nusach: Nusach.ashkenaz,
    );

    expect(
      liturgicalBadges(shabbatRoshChodesh, shacharitShabbat, minchaShabbat),
      ['Rosh Chodesh', 'Day 16 of the Omer', 'Half Hallel'],
    );

    final weekdayRoshChodesh = dayForHebrew(5786, JewishDate.SIVAN, 1);
    final shacharitWeekday = LiturgyEngine.evaluateDay(
      TefillaType.shacharit,
      weekdayRoshChodesh,
      settings,
      nusach: Nusach.ashkenaz,
    );
    final minchaWeekday = LiturgyEngine.evaluateDay(
      TefillaType.mincha,
      weekdayRoshChodesh,
      settings,
      nusach: Nusach.ashkenaz,
    );

    expect(
      liturgicalBadges(weekdayRoshChodesh, shacharitWeekday, minchaWeekday),
      ['Rosh Chodesh', 'Day 45 of the Omer', 'Half Hallel', 'No Tachanun'],
    );
  });

  test('liturgicalBadges detects Chanukah Full Hallel and winter insertions', () {
    final day = dayForHebrew(5786, JewishDate.KISLEV, 26);
    const settings = LiturgySettings();
    final shacharit = LiturgyEngine.evaluateDay(TefillaType.shacharit, day, settings);
    final mincha = LiturgyEngine.evaluateDay(TefillaType.mincha, day, settings);

    expect(
      liturgicalBadges(day, shacharit, mincha),
      ['Chanukah', 'Full Hallel', 'No Tachanun', 'Mashiv HaRuach', "V'Ten Tal U'Matar"],
    );
  });

  test('liturgicalBadges omits noisy defaults on plain summer weekday and flags Friday No Tachanun at Mincha', () {
    final summerWednesday = dayForHebrew(5786, JewishDate.TAMMUZ, 9);
    const settings = LiturgySettings();
    final shacharit = LiturgyEngine.evaluateDay(TefillaType.shacharit, summerWednesday, settings);
    final mincha = LiturgyEngine.evaluateDay(TefillaType.mincha, summerWednesday, settings);
    expect(liturgicalBadges(summerWednesday, shacharit, mincha), isEmpty);

    final summerFriday = dayForHebrew(5786, JewishDate.TAMMUZ, 11);
    final friShacharit = LiturgyEngine.evaluateDay(TefillaType.shacharit, summerFriday, settings);
    final friMincha = LiturgyEngine.evaluateDay(TefillaType.mincha, summerFriday, settings);
    expect(liturgicalBadges(summerFriday, friShacharit, friMincha), ['No Tachanun at Mincha']);
  });

  test('suggestedTefilla uses zmanim boundaries when available and hour fallback otherwise', () {
    final location = CityPreset.jerusalem.toLocation();
    const date = CivilDate(2026, 7, 12);
    final table = ZmanimCalculator.tableForDate(location, date);
    final zone = location.timeZone;

    expect(suggestedTefilla(instantAt(date, zone, 2, 0), table), TefillaType.maariv);
    expect(suggestedTefilla(instantAt(date, zone, 8, 0), table), TefillaType.shacharit);
    expect(suggestedTefilla(instantAt(date, zone, 15, 0), table), TefillaType.mincha);
    expect(suggestedTefilla(instantAt(date, zone, 21, 0), table), TefillaType.maariv);

    expect(suggestedTefilla(DateTime(2026, 7, 12, 3, 0), null), TefillaType.maariv);
    expect(suggestedTefilla(DateTime(2026, 7, 12, 9, 0), null), TefillaType.shacharit);
    expect(suggestedTefilla(DateTime(2026, 7, 12, 15, 0), null), TefillaType.mincha);
    expect(suggestedTefilla(DateTime(2026, 7, 12, 20, 0), null), TefillaType.maariv);
  });

  test('seasonalOccasionTefillot returns seasonal tefillot and excludes 4-9 Av from Kiddush Levana', () {
    expect(
      seasonalOccasionTefillot(dayForHebrew(5786, JewishDate.KISLEV, 25)),
      [TefillaType.chanukka],
    );
    expect(
      seasonalOccasionTefillot(dayForHebrew(5786, JewishDate.ADAR, 13)),
      [TefillaType.esther, TefillaType.kiddushLevana],
    );
    expect(
      seasonalOccasionTefillot(dayForHebrew(5786, JewishDate.ADAR, 14)),
      [TefillaType.esther, TefillaType.kiddushLevana],
    );
    expect(
      seasonalOccasionTefillot(dayForHebrew(5786, JewishDate.ADAR, 15)),
      [TefillaType.esther, TefillaType.kiddushLevana],
    );
    expect(
      seasonalOccasionTefillot(dayForHebrew(5786, JewishDate.NISSAN, 4)),
      [TefillaType.kiddushLevana],
    );
    expect(
      seasonalOccasionTefillot(dayForHebrew(5786, JewishDate.NISSAN, 16)),
      isEmpty,
    );
    expect(
      seasonalOccasionTefillot(dayForHebrew(5786, JewishDate.AV, 5)),
      isEmpty,
    );
    expect(
      seasonalOccasionTefillot(dayForHebrew(5786, JewishDate.AV, 10)),
      [TefillaType.kiddushLevana],
    );
  });
}
