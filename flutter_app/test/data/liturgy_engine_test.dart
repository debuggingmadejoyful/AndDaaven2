import 'package:davening/data/calendar/city_preset.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/hebrew_calendar.dart';
import 'package:davening/data/calendar/israel_mode.dart';
import 'package:davening/data/calendar/jewish_date_provider.dart';
import 'package:davening/data/calendar/kosher_support.dart';
import 'package:davening/data/liturgy/liturgy_engine.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/data/tefilla/tefilla_condition.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:flutter_test/flutter_test.dart';

const defaults = LiturgySettings();

CivilDate dateOf(int jewishYear, int jewishMonth, int jewishDay) =>
    gregorianDateOfHebrew(jewishYear, jewishMonth, jewishDay);

LiturgyRuling evaluate(
  CivilDate date, {
  bool inIsrael = false,
  TefillaType type = TefillaType.shacharit,
  LiturgySettings settings = defaults,
  Nusach nusach = Nusach.ashkenaz,
  bool inJerusalem = false,
  bool isNight = false,
}) =>
    LiturgyEngine.evaluate(
      type,
      date,
      inIsrael,
      settings,
      nusach: nusach,
      inJerusalem: inJerusalem,
      isNight: isNight,
    )!;

extension on LiturgyRuling {
  bool said(TefillaCondition condition) => saidToday[condition]!;
}

CivilDate firstMatching(int jewishYear, int jewishMonth, int jewishDay, bool Function(JewishCalendar) predicate) {
  var date = dateOf(jewishYear, jewishMonth, jewishDay);
  for (var i = 0; i < 7; i++) {
    if (predicate(jewishCalendarFor(date))) return date;
    date = date.plusDays(1);
  }
  throw StateError('no matching day found within a week');
}

CivilDate firstErevRoshChodeshOnWeekday(int jewishYear) {
  for (final month in [JewishDate.CHESHVAN, JewishDate.KISLEV, JewishDate.SHEVAT, JewishDate.IYAR]) {
    final date = dateOf(jewishYear, month, 29);
    final jc = jewishCalendarFor(date);
    if (jc.isErevRoshChodesh() &&
        jc.getDayOfWeek() >= JewishDate.monday &&
        jc.getDayOfWeek() <= JewishDate.thursday) {
      return date;
    }
  }
  throw StateError('no weekday erev rosh chodesh found');
}

int purimMonth(int jewishYear) =>
    JewishCalendar.initDate(jewishYear, JewishDate.TISHREI, 1).isJewishLeapYear() ? JewishDate.ADAR_II : JewishDate.ADAR;

void main() {
  test('rosh chodesh - yaaleh veyavo and hallel said, tachanun not', () {
    final ruling = evaluate(dateOf(5786, JewishDate.IYAR, 1));
    expect(ruling.said(TefillaCondition.yaalehVeyavo), isTrue);
    expect(ruling.said(TefillaCondition.hallel), isTrue);
    expect(ruling.said(TefillaCondition.roshChodesh), isTrue);
    expect(ruling.said(TefillaCondition.tachanun), isFalse);
    expect(ruling.said(TefillaCondition.alHanissim), isFalse);
  });

  test('plain weekday - tachanun said, insertions not', () {
    final date = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.wednesday);
    final ruling = evaluate(date);
    expect(ruling.said(TefillaCondition.tachanun), isTrue);
    expect(ruling.said(TefillaCondition.yaalehVeyavo), isFalse);
    expect(ruling.said(TefillaCondition.hallel), isFalse);
    expect(ruling.said(TefillaCondition.alHanissim), isFalse);
    expect(ruling.said(TefillaCondition.omer), isFalse);
    expect(ruling.omerCount, isNull);
  });

  test('vehu rachum only on monday and thursday when tachanun is said', () {
    final monday = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.monday);
    final wednesday = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.wednesday);
    expect(evaluate(monday).said(TefillaCondition.vehuRachum), isTrue);
    expect(evaluate(wednesday).said(TefillaCondition.vehuRachum), isFalse);
  });

  test('chanuka - al hanissim and hallel said, tachanun not', () {
    final ruling = evaluate(dateOf(5786, JewishDate.KISLEV, 26));
    expect(ruling.said(TefillaCondition.alHanissim), isTrue);
    expect(ruling.said(TefillaCondition.alHanissimChanuka), isTrue);
    expect(ruling.said(TefillaCondition.alHanissimPurim), isFalse);
    expect(ruling.said(TefillaCondition.hallel), isTrue);
    expect(ruling.said(TefillaCondition.tachanun), isFalse);
  });

  test('purim - al hanissim for purim said', () {
    final ruling = evaluate(dateOf(5786, purimMonth(5786), 14));
    expect(ruling.said(TefillaCondition.alHanissim), isTrue);
    expect(ruling.said(TefillaCondition.alHanissimPurim), isTrue);
    expect(ruling.said(TefillaCondition.alHanissimChanuka), isFalse);
    expect(ruling.said(TefillaCondition.tachanun), isFalse);
  });

  test('vten tal umatar starts 7 Cheshvan in Israel but not in the diaspora', () {
    final cheshvan7 = dateOf(5787, JewishDate.CHESHVAN, 7);
    expect(evaluate(cheshvan7, inIsrael: true).said(TefillaCondition.vtenTalUmatar), isTrue);
    expect(evaluate(cheshvan7, inIsrael: false).said(TefillaCondition.vtenTalUmatar), isFalse);
    expect(evaluate(cheshvan7, inIsrael: false).said(TefillaCondition.vtenBracha), isTrue);

    final cheshvan6 = dateOf(5787, JewishDate.CHESHVAN, 6);
    expect(evaluate(cheshvan6, inIsrael: true).said(TefillaCondition.vtenTalUmatar), isFalse);
  });

  test('vten tal umatar in the diaspora starts in early December', () {
    expect(evaluate(const CivilDate(2026, 11, 20)).said(TefillaCondition.vtenTalUmatar), isFalse);
    expect(evaluate(const CivilDate(2026, 12, 10)).said(TefillaCondition.vtenTalUmatar), isTrue);
    expect(evaluate(const CivilDate(2026, 12, 10)).said(TefillaCondition.vtenBracha), isFalse);
  });

  test('mashiv haruach in winter, morid hatal in summer for sefard/edot, omitted for ashkenaz', () {
    final winter = evaluate(dateOf(5787, JewishDate.CHESHVAN, 11));
    expect(winter.said(TefillaCondition.mashivHaruach), isTrue);
    expect(winter.said(TefillaCondition.moridHatal), isFalse);

    final summerAshk = evaluate(dateOf(5786, JewishDate.IYAR, 4), nusach: Nusach.ashkenaz);
    expect(summerAshk.said(TefillaCondition.mashivHaruach), isFalse);
    expect(summerAshk.said(TefillaCondition.moridHatal), isFalse);

    final summerSefard = evaluate(dateOf(5786, JewishDate.IYAR, 4), nusach: Nusach.sefard);
    expect(summerSefard.said(TefillaCondition.mashivHaruach), isFalse);
    expect(summerSefard.said(TefillaCondition.moridHatal), isTrue);

    final summerEdot = evaluate(dateOf(5786, JewishDate.IYAR, 4), nusach: Nusach.edotHamizrach);
    expect(summerEdot.said(TefillaCondition.mashivHaruach), isFalse);
    expect(summerEdot.said(TefillaCondition.moridHatal), isTrue);
  });

  test('rain text is marked recently-switched for 30 days after the switch', () {
    final justSwitched = evaluate(dateOf(5787, JewishDate.TISHREI, 25));
    expect(justSwitched.recentlySwitched, contains(TefillaCondition.mashivHaruach));

    final forced = evaluate(
      dateOf(5787, JewishDate.TISHREI, 25),
      settings: const LiturgySettings(rainOverride: RainOverride.winter),
    );
    expect(forced.recentlySwitched, isEmpty);

    final longSettled = evaluate(dateOf(5786, JewishDate.SHEVAT, 15));
    expect(longSettled.recentlySwitched, isEmpty);
  });

  test('shemini atzeret and pesach I transition days follow service timing', () {
    final sheminiAtzeret = dateOf(5787, JewishDate.TISHREI, 22);
    expect(evaluate(sheminiAtzeret, type: TefillaType.shacharit, nusach: Nusach.ashkenaz).said(TefillaCondition.mashivHaruach), isFalse);
    expect(evaluate(sheminiAtzeret, type: TefillaType.shacharit, nusach: Nusach.ashkenaz).said(TefillaCondition.moridHatal), isFalse);
    expect(evaluate(sheminiAtzeret, type: TefillaType.shacharit, nusach: Nusach.sefard).said(TefillaCondition.moridHatal), isTrue);
    expect(evaluate(sheminiAtzeret, type: TefillaType.mincha).said(TefillaCondition.mashivHaruach), isTrue);
    expect(evaluate(sheminiAtzeret, type: TefillaType.mincha, nusach: Nusach.sefard).said(TefillaCondition.moridHatal), isFalse);
    expect(evaluate(sheminiAtzeret, type: TefillaType.maariv).said(TefillaCondition.mashivHaruach), isTrue);

    final pesachI = dateOf(5786, JewishDate.NISSAN, 15);
    expect(evaluate(pesachI, type: TefillaType.maariv).said(TefillaCondition.mashivHaruach), isTrue);
    expect(evaluate(pesachI, type: TefillaType.maariv, nusach: Nusach.sefard).said(TefillaCondition.moridHatal), isFalse);
    expect(evaluate(pesachI, type: TefillaType.shacharit).said(TefillaCondition.mashivHaruach), isTrue);
    expect(evaluate(pesachI, type: TefillaType.shacharit, nusach: Nusach.sefard).said(TefillaCondition.moridHatal), isFalse);
    expect(evaluate(pesachI, type: TefillaType.mincha).said(TefillaCondition.mashivHaruach), isFalse);
    expect(evaluate(pesachI, type: TefillaType.mincha, nusach: Nusach.ashkenaz).said(TefillaCondition.moridHatal), isFalse);
    expect(evaluate(pesachI, type: TefillaType.mincha, nusach: Nusach.sefard).said(TefillaCondition.moridHatal), isTrue);
  });

  test('omer count on lag baomer', () {
    final ruling = evaluate(dateOf(5786, JewishDate.IYAR, 18));
    expect(ruling.said(TefillaCondition.omer), isTrue);
    expect(ruling.omerCount, 33);
    expect(ruling.omerCountHebrew, isNotNull);
  });

  test('ledavid from rosh chodesh elul through sukkot', () {
    expect(evaluate(dateOf(5786, JewishDate.ELUL, 10)).said(TefillaCondition.ledavid), isTrue);
    expect(evaluate(dateOf(5787, JewishDate.TISHREI, 5)).said(TefillaCondition.ledavid), isTrue);
    expect(evaluate(dateOf(5787, JewishDate.CHESHVAN, 12)).said(TefillaCondition.ledavid), isFalse);
  });

  test('aseret yemei teshuva additions said between rosh hashana and yom kippur', () {
    final ruling = evaluate(dateOf(5787, JewishDate.TISHREI, 5));
    expect(ruling.said(TefillaCondition.aseretYemeiTeshuva), isTrue);
    expect(ruling.said(TefillaCondition.avinuMalkenu), isTrue);
    expect(evaluate(dateOf(5787, JewishDate.CHESHVAN, 12)).said(TefillaCondition.aseretYemeiTeshuva), isFalse);
  });

  test('fast day - aneinu and avinu malkenu said', () {
    final ruling = evaluate(dateOf(5786, JewishDate.TEVES, 10));
    expect(ruling.said(TefillaCondition.fastDay), isTrue);
    expect(ruling.said(TefillaCondition.avinuMalkenu), isTrue);
  });

  test('erev rosh chodesh - tachanun said at shacharit but not at mincha', () {
    final erevRoshChodesh = firstErevRoshChodeshOnWeekday(5787);
    expect(evaluate(erevRoshChodesh, type: TefillaType.shacharit).said(TefillaCondition.tachanun), isTrue);
    expect(evaluate(erevRoshChodesh, type: TefillaType.mincha).said(TefillaCondition.tachanun), isFalse);
  });

  test('maariv never has tachanun', () {
    final date = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.wednesday);
    expect(evaluate(date, type: TefillaType.maariv).said(TefillaCondition.tachanun), isFalse);
  });

  test('master switch off returns no ruling', () {
    expect(
      LiturgyEngine.evaluate(
        TefillaType.shacharit,
        dateOf(5786, JewishDate.IYAR, 1),
        false,
        const LiturgySettings(enabled: false),
      ),
      isNull,
    );
  });

  test('per-condition overrides force show and hide', () {
    final roshChodesh = dateOf(5786, JewishDate.IYAR, 1);
    const settings = LiturgySettings(
      conditionOverrides: {
        TefillaCondition.yaalehVeyavo: ConditionOverride.hide,
        TefillaCondition.tachanun: ConditionOverride.show,
      },
    );
    final ruling = evaluate(roshChodesh, settings: settings);
    expect(ruling.said(TefillaCondition.yaalehVeyavo), isFalse);
    expect(ruling.said(TefillaCondition.tachanun), isTrue);
  });

  test('rain override forces the summer texts in mid-winter', () {
    final winter = dateOf(5787, JewishDate.TEVES, 5);
    final ruling = evaluate(winter, settings: const LiturgySettings(rainOverride: RainOverride.summer));
    expect(ruling.said(TefillaCondition.mashivHaruach), isFalse);
    expect(ruling.said(TefillaCondition.moridHatal), isTrue);
    expect(ruling.said(TefillaCondition.vtenTalUmatar), isFalse);
    expect(ruling.said(TefillaCondition.vtenBracha), isTrue);
  });

  group('KosherJava calendar parity edge cases', () {
    test('erev rosh hashana is not yom tov, so tachanun is said at shacharit', () {
      final erevRoshHashana = dateOf(5786, JewishDate.ELUL, 29);
      expect(evaluate(erevRoshHashana).said(TefillaCondition.tachanun), isTrue);
    });

    test('isru chag after sukkot has no tachanun in Israel or the diaspora', () {
      expect(evaluate(dateOf(5786, JewishDate.TISHREI, 23), inIsrael: true).said(TefillaCondition.tachanun), isFalse);
      expect(evaluate(dateOf(5786, JewishDate.TISHREI, 24)).said(TefillaCondition.tachanun), isFalse);
    });

    test('hoshana rabba counts as chol hamoed', () {
      expect(evaluate(dateOf(5786, JewishDate.TISHREI, 21)).said(TefillaCondition.cholHamoed), isTrue);
    });

    test('vten tal umatar in Israel is not marked recently switched in December', () {
      final ruling = evaluate(const CivilDate(2025, 12, 10), inIsrael: true);
      expect(ruling.recentlySwitched, isNot(contains(TefillaCondition.vtenTalUmatar)));
    });

    test('17 Tammuz on Shabbat is not a fast; the fast moves to Sunday', () {
      final shabbat = dateOf(5789, JewishDate.TAMMUZ, 17);
      expect(jewishCalendarFor(shabbat).getDayOfWeek(), JewishDate.saturday);
      expect(evaluate(shabbat).said(TefillaCondition.fastDay), isFalse);
      expect(evaluate(shabbat.plusDays(1)).said(TefillaCondition.fastDay), isTrue);
    });
  });

  group('Phase 2 liturgy and calendar fixes', () {
    test('avinu malkenu is excluded on shabbat, erev yom kippur, and friday mincha', () {
      final shabbatShuva = firstMatching(5787, JewishDate.TISHREI, 3, (jc) => jc.getDayOfWeek() == JewishDate.saturday);
      expect(evaluate(shabbatShuva).said(TefillaCondition.avinuMalkenu), isFalse);
      expect(evaluate(shabbatShuva, type: TefillaType.mincha).said(TefillaCondition.avinuMalkenu), isFalse);

      final erevYomKippur = dateOf(5787, JewishDate.TISHREI, 9);
      expect(evaluate(erevYomKippur).said(TefillaCondition.avinuMalkenu), isFalse);
      expect(evaluate(erevYomKippur, type: TefillaType.mincha).said(TefillaCondition.avinuMalkenu), isFalse);

      final yomKippurWeekday = dateOf(5787, JewishDate.TISHREI, 10);
      expect(jewishCalendarFor(yomKippurWeekday).getDayOfWeek(), isNot(JewishDate.saturday));
      expect(evaluate(yomKippurWeekday).said(TefillaCondition.avinuMalkenu), isTrue);

      final fridayTevet10 = dateOf(5785, JewishDate.TEVES, 10);
      expect(jewishCalendarFor(fridayTevet10).getDayOfWeek(), JewishDate.friday);
      expect(evaluate(fridayTevet10, type: TefillaType.shacharit).said(TefillaCondition.avinuMalkenu), isTrue);
      expect(evaluate(fridayTevet10, type: TefillaType.mincha).said(TefillaCondition.avinuMalkenu), isFalse);
    });

    test('minor fasts do not trigger fastDay at maariv, while tisha beav does', () {
      final tevet10 = dateOf(5786, JewishDate.TEVES, 10);
      expect(evaluate(tevet10, type: TefillaType.shacharit).said(TefillaCondition.fastDay), isTrue);
      expect(evaluate(tevet10, type: TefillaType.mincha).said(TefillaCondition.fastDay), isTrue);
      expect(evaluate(tevet10, type: TefillaType.maariv).said(TefillaCondition.fastDay), isFalse);
      expect(evaluate(tevet10, type: TefillaType.mincha).said(TefillaCondition.tishaBeav), isFalse);

      final tishaBeav = dateOf(5786, JewishDate.AV, 9);
      expect(evaluate(tishaBeav, type: TefillaType.maariv).said(TefillaCondition.fastDay), isTrue);
      expect(evaluate(tishaBeav, type: TefillaType.mincha).said(TefillaCondition.tishaBeav), isTrue);
    });

    test('shushan purim applies in jerusalem and not outside jerusalem', () {
      final month = purimMonth(5786);
      final purim14 = dateOf(5786, month, 14);
      final shushan15 = dateOf(5786, month, 15);

      expect(evaluate(purim14, inIsrael: true, inJerusalem: false).said(TefillaCondition.alHanissimPurim), isTrue);
      expect(evaluate(shushan15, inIsrael: true, inJerusalem: false).said(TefillaCondition.alHanissimPurim), isFalse);

      expect(evaluate(purim14, inIsrael: true, inJerusalem: true).said(TefillaCondition.alHanissim), isFalse);
      expect(evaluate(purim14, inIsrael: true, inJerusalem: true).said(TefillaCondition.alHanissimPurim), isFalse);
      expect(evaluate(shushan15, inIsrael: true, inJerusalem: true).said(TefillaCondition.alHanissim), isTrue);
      expect(evaluate(shushan15, inIsrael: true, inJerusalem: true).said(TefillaCondition.alHanissimPurim), isTrue);
    });

    test('new conditions evaluate accurately across calendar dates', () {
      final cholPesach = dateOf(5786, JewishDate.NISSAN, 17);
      final cholSukkot = dateOf(5787, JewishDate.TISHREI, 17);
      expect(evaluate(cholPesach).said(TefillaCondition.cholHamoedPesach), isTrue);
      expect(evaluate(cholSukkot).said(TefillaCondition.cholHamoedPesach), isFalse);
      expect(evaluate(cholPesach).said(TefillaCondition.fullHallel), isFalse);
      expect(evaluate(cholSukkot).said(TefillaCondition.fullHallel), isTrue);

      final pesachI = dateOf(5786, JewishDate.NISSAN, 15);
      final pesachII = dateOf(5786, JewishDate.NISSAN, 16);
      expect(evaluate(pesachI).said(TefillaCondition.fullHallel), isTrue);
      expect(evaluate(pesachII, inIsrael: false).said(TefillaCondition.fullHallel), isTrue);
      expect(evaluate(pesachII, inIsrael: true).said(TefillaCondition.fullHallel), isFalse);

      final sunday = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.sunday);
      expect(sunday, isNotNull);
      expect(evaluate(sunday, type: TefillaType.maariv).said(TefillaCondition.motzaeiShabbat), isTrue);
      expect(evaluate(sunday, type: TefillaType.shacharit).said(TefillaCondition.motzaeiShabbat), isFalse);
      expect(evaluate(sunday.plusDays(1), type: TefillaType.maariv).said(TefillaCondition.motzaeiShabbat), isFalse);
      expect(evaluate(sunday).dayOfWeek, JewishDate.sunday);

      expect(evaluate(sunday, inIsrael: false).said(TefillaCondition.diasporaOnly), isTrue);
      expect(evaluate(sunday, inIsrael: true).said(TefillaCondition.diasporaOnly), isFalse);

      final shabbat = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.saturday);
      expect(evaluate(shabbat).said(TefillaCondition.shabbat), isTrue);
      expect(evaluate(sunday).said(TefillaCondition.shabbat), isFalse);

      final shavuot = dateOf(5786, JewishDate.SIVAN, 6);
      final roshChodesh = dateOf(5786, JewishDate.IYAR, 1);
      final chanuka = dateOf(5786, JewishDate.KISLEV, 26);
      expect(evaluate(shavuot).said(TefillaCondition.yomTov), isTrue);
      expect(evaluate(cholPesach).said(TefillaCondition.yomTov), isFalse);
      expect(evaluate(roshChodesh).said(TefillaCondition.yomTov), isFalse);
      expect(evaluate(chanuka).said(TefillaCondition.yomTov), isFalse);

      final erevPesach = dateOf(5786, JewishDate.NISSAN, 14);
      final erevYk = dateOf(5787, JewishDate.TISHREI, 9);
      expect(evaluate(erevPesach).said(TefillaCondition.mizmorLetoda), isFalse);
      expect(evaluate(cholPesach).said(TefillaCondition.mizmorLetoda), isFalse);
      expect(evaluate(erevYk).said(TefillaCondition.mizmorLetoda), isFalse);
      expect(evaluate(roshChodesh).said(TefillaCondition.mizmorLetoda), isTrue);

      expect(evaluate(roshChodesh).said(TefillaCondition.lamnatzeach), isFalse);
      expect(evaluate(sunday).said(TefillaCondition.lamnatzeach), isTrue);
    });

    test('magdil and migdol follow weekday, shabbat, yom tov, rosh chodesh, chol hamoed, and motzaei shabbat', () {
      final wednesday = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.wednesday);
      final wednesdayDay = evaluate(wednesday, type: TefillaType.berachot, isNight: false);
      expect(wednesdayDay.said(TefillaCondition.magdil), isTrue);
      expect(wednesdayDay.said(TefillaCondition.migdol), isFalse);

      final wednesdayNight = evaluate(wednesday, type: TefillaType.berachot, isNight: true);
      expect(wednesdayNight.said(TefillaCondition.magdil), isTrue);
      expect(wednesdayNight.said(TefillaCondition.migdol), isFalse);

      final shabbat = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.saturday);
      final fridayNight = evaluate(shabbat, type: TefillaType.berachot, isNight: true);
      expect(fridayNight.said(TefillaCondition.magdil), isFalse);
      expect(fridayNight.said(TefillaCondition.migdol), isTrue);

      final shabbatDay = evaluate(shabbat, type: TefillaType.berachot, isNight: false);
      expect(shabbatDay.said(TefillaCondition.magdil), isFalse);
      expect(shabbatDay.said(TefillaCondition.migdol), isTrue);

      final sunday = shabbat.plusDays(1);
      final motzaeiShabbatEvening = evaluate(sunday, type: TefillaType.berachot, isNight: true);
      expect(motzaeiShabbatEvening.said(TefillaCondition.magdil), isFalse);
      expect(motzaeiShabbatEvening.said(TefillaCondition.migdol), isTrue);

      final jerusalem = CityPreset.jerusalem.toLocation();
      final zone = TimeZones.location('Asia/Jerusalem');

      final motzaeiShabbatAfterSunset = JewishDateProvider.liturgicalDay(
        instantAt(shabbat, zone, 23, 0),
        jerusalem,
        IsraelMode.auto,
        zone,
      );
      final motzaeiShabbatDayRuling =
          LiturgyEngine.evaluateDay(TefillaType.berachot, motzaeiShabbatAfterSunset, defaults)!;
      expect(motzaeiShabbatDayRuling.said(TefillaCondition.magdil), isFalse);
      expect(motzaeiShabbatDayRuling.said(TefillaCondition.migdol), isTrue);

      final melavehMalkahAfterMidnightDay = JewishDateProvider.liturgicalDay(
        instantAt(sunday, zone, 1, 0),
        jerusalem,
        IsraelMode.auto,
        zone,
      );
      final melavehMalkahRuling =
          LiturgyEngine.evaluateDay(TefillaType.berachot, melavehMalkahAfterMidnightDay, defaults)!;
      expect(melavehMalkahRuling.said(TefillaCondition.magdil), isFalse);
      expect(melavehMalkahRuling.said(TefillaCondition.migdol), isTrue);

      final sundayDaytime = JewishDateProvider.liturgicalDay(
        instantAt(sunday, zone, 12, 0),
        jerusalem,
        IsraelMode.auto,
        zone,
      );
      final sundayDaytimeRuling = LiturgyEngine.evaluateDay(TefillaType.berachot, sundayDaytime, defaults)!;
      expect(sundayDaytimeRuling.said(TefillaCondition.magdil), isTrue);
      expect(sundayDaytimeRuling.said(TefillaCondition.migdol), isFalse);

      final sundayDay = evaluate(sunday, type: TefillaType.berachot, isNight: false);
      expect(sundayDay.said(TefillaCondition.magdil), isTrue);
      expect(sundayDay.said(TefillaCondition.migdol), isFalse);

      final roshChodesh = dateOf(5786, JewishDate.IYAR, 1);
      final roshChodeshRuling = evaluate(roshChodesh, type: TefillaType.berachot, isNight: false);
      expect(roshChodeshRuling.said(TefillaCondition.magdil), isFalse);
      expect(roshChodeshRuling.said(TefillaCondition.migdol), isTrue);

      final cholHamoed = dateOf(5786, JewishDate.NISSAN, 17);
      final cholHamoedRuling = evaluate(cholHamoed, type: TefillaType.berachot, isNight: false);
      expect(cholHamoedRuling.said(TefillaCondition.magdil), isFalse);
      expect(cholHamoedRuling.said(TefillaCondition.migdol), isTrue);

      final yomTov = dateOf(5786, JewishDate.SIVAN, 6);
      final yomTovRuling = evaluate(yomTov, type: TefillaType.berachot, isNight: false);
      expect(yomTovRuling.said(TefillaCondition.magdil), isFalse);
      expect(yomTovRuling.said(TefillaCondition.migdol), isTrue);
    });

    test('stateOfIsrael defaults to true and can be hidden via override', () {
      final weekday = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.wednesday);
      expect(evaluate(weekday, type: TefillaType.berachot).said(TefillaCondition.stateOfIsrael), isTrue);

      final hidden = evaluate(
        weekday,
        type: TefillaType.berachot,
        settings: const LiturgySettings(
          conditionOverrides: {TefillaCondition.stateOfIsrael: ConditionOverride.hide},
        ),
      );
      expect(hidden.said(TefillaCondition.stateOfIsrael), isFalse);
    });

    test('torahReading is true on Mon/Thu, Shabbat, Rosh Chodesh, Yom Tov, Chol HaMoed, Chanukah, Purim, and fast days', () {
      final monday = firstMatching(5787, JewishDate.CHESHVAN, 11, (jc) => jc.getDayOfWeek() == JewishDate.monday);
      expect(evaluate(monday).said(TefillaCondition.torahReading), isTrue);
      expect(evaluate(monday.plusDays(1)).said(TefillaCondition.torahReading), isFalse);
      expect(evaluate(monday.plusDays(2)).said(TefillaCondition.torahReading), isFalse);
      expect(evaluate(monday.plusDays(3)).said(TefillaCondition.torahReading), isTrue);
      expect(evaluate(monday.plusDays(4)).said(TefillaCondition.torahReading), isFalse);
      expect(evaluate(monday.plusDays(5)).said(TefillaCondition.torahReading), isTrue);
      expect(evaluate(monday.plusDays(6)).said(TefillaCondition.torahReading), isFalse);

      final roshChodeshTuesday = firstMatching(5786, JewishDate.TEVES, 1, (jc) => jc.isRoshChodesh());
      expect(evaluate(roshChodeshTuesday).said(TefillaCondition.torahReading), isTrue);

      final chanukahWednesday = firstMatching(5786, JewishDate.KISLEV, 25, (jc) => jc.isChanukah() && jc.getDayOfWeek() == JewishDate.wednesday);
      expect(evaluate(chanukahWednesday).said(TefillaCondition.torahReading), isTrue);

      final tevet10 = dateOf(5786, JewishDate.TEVES, 10);
      expect(evaluate(tevet10).said(TefillaCondition.torahReading), isTrue);

      final cholHamoed = dateOf(5786, JewishDate.NISSAN, 17);
      expect(evaluate(cholHamoed).said(TefillaCondition.torahReading), isTrue);

      final month = purimMonth(5786);
      final purim14 = dateOf(5786, month, 14);
      final shushan15 = dateOf(5786, month, 15);
      expect(evaluate(purim14, inIsrael: true, inJerusalem: false).said(TefillaCondition.torahReading), isTrue);
      expect(evaluate(shushan15, inIsrael: true, inJerusalem: true).said(TefillaCondition.torahReading), isTrue);
      if (jewishCalendarFor(purim14).getDayOfWeek() != JewishDate.monday &&
          jewishCalendarFor(purim14).getDayOfWeek() != JewishDate.thursday) {
        expect(evaluate(purim14, inIsrael: true, inJerusalem: true).said(TefillaCondition.torahReading), isFalse);
      }
    });
  });
}
