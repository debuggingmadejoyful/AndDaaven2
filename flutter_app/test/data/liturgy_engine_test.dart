import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/kosher_support.dart';
import 'package:davening/data/liturgy/liturgy_engine.dart';
import 'package:davening/data/tefilla/tefilla_condition.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosher_dart/kosher_dart.dart';

const defaults = LiturgySettings();

CivilDate dateOf(int jewishYear, int jewishMonth, int jewishDay) =>
    gregorianDateOfHebrew(jewishYear, jewishMonth, jewishDay);

LiturgyRuling evaluate(
  CivilDate date, {
  bool inIsrael = false,
  TefillaType type = TefillaType.shacharit,
  LiturgySettings settings = defaults,
}) =>
    LiturgyEngine.evaluate(type, date, inIsrael, settings)!;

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

  test('mashiv haruach in winter, morid hatal in summer', () {
    final winter = evaluate(dateOf(5787, JewishDate.CHESHVAN, 11));
    expect(winter.said(TefillaCondition.mashivHaruach), isTrue);
    expect(winter.said(TefillaCondition.moridHatal), isFalse);

    final summer = evaluate(dateOf(5786, JewishDate.IYAR, 4));
    expect(summer.said(TefillaCondition.mashivHaruach), isFalse);
    expect(summer.said(TefillaCondition.moridHatal), isTrue);
  });

  test('rain text is marked recently-switched for 30 days after the switch', () {
    final justSwitched = evaluate(dateOf(5787, JewishDate.TISHREI, 25));
    expect(justSwitched.recentlySwitched, contains(TefillaCondition.mashivHaruach));

    final longSettled = evaluate(dateOf(5786, JewishDate.SHEVAT, 15));
    expect(longSettled.recentlySwitched, isEmpty);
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

  group('divergences from kosher_dart fixed by porting KosherJava', () {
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
}
