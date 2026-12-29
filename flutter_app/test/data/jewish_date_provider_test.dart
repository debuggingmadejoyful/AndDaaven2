import 'package:davening/data/calendar/city_preset.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/israel_mode.dart';
import 'package:davening/data/calendar/jewish_date_provider.dart';
import 'package:davening/data/calendar/kosher_support.dart';
import 'package:davening/data/calendar/location_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime instantIn(CivilDate date, int hour, int minute, String zoneId) =>
    instantAt(date, TimeZones.location(zoneId), hour, minute);

int minutesOfDay(DateTime local) => local.hour * 60 + local.minute;

void main() {
  final jerusalemZone = TimeZones.location('Asia/Jerusalem');
  final jerusalem = CityPreset.jerusalem.toLocation();
  final newYork = CityPreset.newYork.toLocation();

  test('liturgicalDate before sunset returns same civil day', () {
    final now = instantIn(const CivilDate(2026, 7, 12), 12, 0, 'Asia/Jerusalem');
    final result = JewishDateProvider.liturgicalDate(now, jerusalem, jerusalemZone);
    expect(result.gregorianDate, const CivilDate(2026, 7, 12));
  });

  test('liturgicalDate after sunset returns next civil day', () {
    final now = instantIn(const CivilDate(2026, 7, 12), 23, 0, 'Asia/Jerusalem');
    final result = JewishDateProvider.liturgicalDate(now, jerusalem, jerusalemZone);
    expect(result.gregorianDate, const CivilDate(2026, 7, 13));
  });

  test('liturgicalDate after midnight before dawn does not double advance', () {
    final now = instantIn(const CivilDate(2026, 7, 13), 0, 30, 'Asia/Jerusalem');
    final result = JewishDateProvider.liturgicalDate(now, jerusalem, jerusalemZone);
    expect(result.gregorianDate, const CivilDate(2026, 7, 13));
  });

  test('nextRolloverAt lands on the correct evening sunset', () {
    final beforeSunset = JewishDateProvider.liturgicalDate(
      instantIn(const CivilDate(2026, 7, 12), 12, 0, 'Asia/Jerusalem'),
      jerusalem,
      jerusalemZone,
    );
    final beforeRollover = inZone(beforeSunset.nextRolloverAt, jerusalemZone);
    expect(CivilDate.of(beforeRollover), const CivilDate(2026, 7, 12));
    expect(minutesOfDay(beforeRollover), greaterThan(19 * 60));
    expect(minutesOfDay(beforeRollover), lessThan(20 * 60 + 30));

    final afterSunset = JewishDateProvider.liturgicalDate(
      instantIn(const CivilDate(2026, 7, 12), 23, 0, 'Asia/Jerusalem'),
      jerusalem,
      jerusalemZone,
    );
    final afterRollover = inZone(afterSunset.nextRolloverAt, jerusalemZone);
    expect(CivilDate.of(afterRollover), const CivilDate(2026, 7, 13));
    expect(minutesOfDay(afterRollover), greaterThan(19 * 60));
    expect(minutesOfDay(afterRollover), lessThan(20 * 60 + 30));
  });

  test('fallback rollover before 1800 keeps same day', () {
    final fallbackZone = TimeZones.location('Africa/Johannesburg');
    final now = instantIn(const CivilDate(2026, 7, 12), 17, 59, 'Africa/Johannesburg');
    final result = JewishDateProvider.liturgicalDate(now, null, fallbackZone);
    expect(result.gregorianDate, const CivilDate(2026, 7, 12));
    expect(result.nextRolloverAt, instantIn(const CivilDate(2026, 7, 12), 18, 0, 'Africa/Johannesburg'));
  });

  test('fallback rollover at exactly 1800 advances to next day', () {
    final fallbackZone = TimeZones.location('Africa/Johannesburg');
    final now = instantIn(const CivilDate(2026, 7, 12), 18, 0, 'Africa/Johannesburg');
    final result = JewishDateProvider.liturgicalDate(now, null, fallbackZone);
    expect(result.gregorianDate, const CivilDate(2026, 7, 13));
  });

  test('same instant rolls over differently for different manual locations', () {
    final now = instantIn(const CivilDate(2026, 7, 12), 23, 0, 'Asia/Jerusalem');
    final jerusalemResult = JewishDateProvider.liturgicalDate(now, jerusalem, jerusalemZone);
    final newYorkResult = JewishDateProvider.liturgicalDate(now, newYork, TimeZones.location('America/New_York'));
    expect(jerusalemResult.gregorianDate, const CivilDate(2026, 7, 13));
    expect(newYorkResult.gregorianDate, const CivilDate(2026, 7, 12));
  });

  test('winter sunset in Jerusalem precedes the fixed 1800 fallback', () {
    const date = CivilDate(2026, 1, 15);

    final eighteenHundred = JewishDateProvider.liturgicalDate(
      instantIn(date, 18, 0, 'Asia/Jerusalem'),
      jerusalem,
      jerusalemZone,
    );
    expect(eighteenHundred.gregorianDate, date.plusDays(1));

    final fallbackAt1730 = JewishDateProvider.liturgicalDate(
      instantIn(date, 17, 30, 'Asia/Jerusalem'),
      null,
      jerusalemZone,
    );
    expect(fallbackAt1730.gregorianDate, date);

    final jerusalemAt1730 = JewishDateProvider.liturgicalDate(
      instantIn(date, 17, 30, 'Asia/Jerusalem'),
      jerusalem,
      jerusalemZone,
    );
    expect(jerusalemAt1730.gregorianDate, date.plusDays(1));
  });

  test('resolveInIsrael resolves AUTO ISRAEL and DIASPORA modes', () {
    expect(JewishDateProvider.resolveInIsrael(IsraelMode.auto, jerusalem), isTrue);
    expect(JewishDateProvider.resolveInIsrael(IsraelMode.auto, newYork), isFalse);
    expect(JewishDateProvider.resolveInIsrael(IsraelMode.auto, null), isFalse);
    expect(JewishDateProvider.resolveInIsrael(IsraelMode.israel, newYork), isTrue);
    expect(JewishDateProvider.resolveInIsrael(IsraelMode.israel, null), isTrue);
    expect(JewishDateProvider.resolveInIsrael(IsraelMode.diaspora, jerusalem), isFalse);
  });

  test('isInIsrael bounding box classifies cities correctly', () {
    expect(LocationRepository.isInIsrael(31.778, 35.235), isTrue);
    expect(LocationRepository.isInIsrael(29.558, 34.951), isTrue);
    expect(LocationRepository.isInIsrael(32.99, 35.69), isTrue);
    expect(LocationRepository.isInIsrael(31.95, 35.93), isFalse);
    expect(LocationRepository.isInIsrael(30.04, 31.24), isFalse);
    expect(LocationRepository.isInIsrael(40.65, -73.95), isFalse);
  });

  test('liturgicalDay end to end computes Israel date and formatted strings', () {
    final noon = instantIn(const CivilDate(2026, 7, 12), 12, 0, 'Asia/Jerusalem');
    final day = JewishDateProvider.liturgicalDay(noon, jerusalem, IsraelMode.auto, jerusalemZone);

    expect(day.inIsrael, isTrue);
    expect(day.jewishCalendar.inIsrael, isTrue);
    expect(day.hebrewDate, isNotEmpty);
    expect(day.hebrewDate.runes.any((rune) => rune >= 0x0590 && rune <= 0x05FF), isTrue,
        reason: "expected Hebrew letters in '${day.hebrewDate}'");
    expect(RegExp(r'^\d{1,2} \w+ 5786$').hasMatch(day.englishDate), isTrue,
        reason: "unexpected english date format '${day.englishDate}'");

    final expectedToday = jewishCalendarFor(const CivilDate(2026, 7, 12));
    expect(day.jewishCalendar.getJewishYear(), expectedToday.getJewishYear());
    expect(day.jewishCalendar.getJewishMonth(), expectedToday.getJewishMonth());
    expect(day.jewishCalendar.getJewishDayOfMonth(), expectedToday.getJewishDayOfMonth());

    final night = instantIn(const CivilDate(2026, 7, 12), 23, 0, 'Asia/Jerusalem');
    final nightDay = JewishDateProvider.liturgicalDay(night, jerusalem, IsraelMode.auto, jerusalemZone);

    final expectedTomorrow = jewishCalendarFor(const CivilDate(2026, 7, 13));
    expect(nightDay.jewishCalendar.getJewishYear(), expectedTomorrow.getJewishYear());
    expect(nightDay.jewishCalendar.getJewishMonth(), expectedTomorrow.getJewishMonth());
    expect(nightDay.jewishCalendar.getJewishDayOfMonth(), expectedTomorrow.getJewishDayOfMonth());
    expect(nightDay.jewishCalendar.getJewishDayOfMonth(), isNot(day.jewishCalendar.getJewishDayOfMonth()));
  });

  test('liturgicalDay Israel mode switching changes inIsrael on the jewish calendar', () {
    final zone = TimeZones.location('America/New_York');
    final now = instantIn(const CivilDate(2026, 7, 12), 12, 0, 'America/New_York');
    final israelMode = JewishDateProvider.liturgicalDay(now, newYork, IsraelMode.israel, zone);
    final diasporaMode = JewishDateProvider.liturgicalDay(now, newYork, IsraelMode.diaspora, zone);
    expect(israelMode.jewishCalendar.inIsrael, isTrue);
    expect(diasporaMode.jewishCalendar.inIsrael, isFalse);
  });

  test('liturgicalDay formats the Hebrew date, English date and parasha like KosherJava', () {
    final noon = instantIn(const CivilDate(2025, 9, 1), 12, 0, 'America/New_York');
    final day = JewishDateProvider.liturgicalDay(noon, newYork, IsraelMode.auto, newYork.timeZone);
    expect(day.hebrewDate, 'ח׳ אלול תשפ״ה');
    expect(day.englishDate, '8 Elul 5785');
    expect(day.parsha, 'Ki Seitzei');

    final cheshvan = JewishDateProvider.liturgicalDay(
      instantIn(const CivilDate(2025, 10, 23), 12, 0, 'America/New_York'),
      newYork,
      IsraelMode.auto,
      newYork.timeZone,
    );
    expect(cheshvan.hebrewDate, 'א׳ חשון תשפ״ו');
  });

  test('watch re-emits at sunset rollover and at civil midnight', () {
    fakeAsync((async) {
      final start = instantIn(const CivilDate(2026, 7, 12), 12, 0, 'Asia/Jerusalem');
      final provider = JewishDateProvider(clock: () => start.add(async.elapsed), fallbackZone: jerusalemZone);
      final days = <LiturgicalDay>[];
      final subscription = provider.watch(jerusalem, IsraelMode.auto).listen(days.add);

      async.flushMicrotasks();
      expect(days, hasLength(1));
      expect(days.single.gregorianDate, const CivilDate(2026, 7, 12));

      async.elapse(days.single.nextRolloverAt.difference(start) + const Duration(seconds: 2));
      expect(days, hasLength(2));
      expect(days.last.gregorianDate, const CivilDate(2026, 7, 13));

      final midnight = instantIn(const CivilDate(2026, 7, 13), 0, 0, 'Asia/Jerusalem');
      async.elapse(midnight.difference(start.add(async.elapsed)) + const Duration(seconds: 2));
      expect(days, hasLength(3));
      expect(days.last.gregorianDate, const CivilDate(2026, 7, 13));

      subscription.cancel();
      async.elapse(const Duration(days: 2));
      expect(days, hasLength(3));
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('liturgicalDate tracks isNight before dawn, during daytime, and after sunset', () {
    final beforeDawn = instantIn(const CivilDate(2026, 7, 12), 2, 0, 'Asia/Jerusalem');
    final beforeDawnResult = JewishDateProvider.liturgicalDate(beforeDawn, jerusalem, jerusalemZone);
    expect(beforeDawnResult.gregorianDate, const CivilDate(2026, 7, 12));
    expect(beforeDawnResult.isNight, isTrue);

    final daytime = instantIn(const CivilDate(2026, 7, 12), 12, 0, 'Asia/Jerusalem');
    final daytimeResult = JewishDateProvider.liturgicalDate(daytime, jerusalem, jerusalemZone);
    expect(daytimeResult.gregorianDate, const CivilDate(2026, 7, 12));
    expect(daytimeResult.isNight, isFalse);

    final afterSunset = instantIn(const CivilDate(2026, 7, 12), 23, 0, 'Asia/Jerusalem');
    final afterSunsetResult = JewishDateProvider.liturgicalDate(afterSunset, jerusalem, jerusalemZone);
    expect(afterSunsetResult.gregorianDate, const CivilDate(2026, 7, 13));
    expect(afterSunsetResult.isNight, isTrue);

    final fallbackBeforeDawn = JewishDateProvider.liturgicalDate(
      instantIn(const CivilDate(2026, 7, 12), 4, 59, 'Asia/Jerusalem'),
      null,
      jerusalemZone,
    );
    expect(fallbackBeforeDawn.isNight, isTrue);

    final fallbackAtDawn = JewishDateProvider.liturgicalDate(
      instantIn(const CivilDate(2026, 7, 12), 5, 0, 'Asia/Jerusalem'),
      null,
      jerusalemZone,
    );
    expect(fallbackAtDawn.isNight, isFalse);
  });

  test('watch flips isNight from true to false at Sunday dawn after Motzaei Shabbat', () {
    fakeAsync((async) {
      final start = instantIn(const CivilDate(2026, 7, 12), 2, 0, 'Asia/Jerusalem');
      final provider = JewishDateProvider(clock: () => start.add(async.elapsed), fallbackZone: jerusalemZone);
      final days = <LiturgicalDay>[];
      final subscription = provider.watch(jerusalem, IsraelMode.auto).listen(days.add);

      async.flushMicrotasks();
      expect(days, hasLength(1));
      expect(days.single.gregorianDate, const CivilDate(2026, 7, 12));
      expect(days.single.jewishCalendar.getDayOfWeek(), 1);
      expect(days.single.isNight, isTrue);

      final dawn = JewishDateProvider.dawnInstant(const CivilDate(2026, 7, 12), jerusalem, jerusalemZone);
      async.elapse(dawn.difference(start) + const Duration(seconds: 2));
      expect(days, hasLength(2));
      expect(days.last.gregorianDate, const CivilDate(2026, 7, 12));
      expect(days.last.isNight, isFalse);

      subscription.cancel();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('watch uses the 18:00 fallback with no location', () {
    fakeAsync((async) {
      final start = instantIn(const CivilDate(2026, 7, 12), 17, 0, 'Asia/Jerusalem');
      final provider = JewishDateProvider(clock: () => start.add(async.elapsed), fallbackZone: jerusalemZone);
      final days = <LiturgicalDay>[];
      final subscription = provider.watch(null, IsraelMode.auto).listen(days.add);
      async.flushMicrotasks();
      expect(days.single.usesFallbackRollover, isTrue);
      expect(days.single.nextRolloverAt, instantIn(const CivilDate(2026, 7, 12), 18, 0, 'Asia/Jerusalem'));
      async.elapse(const Duration(hours: 1, seconds: 2));
      expect(days.last.gregorianDate, const CivilDate(2026, 7, 13));
      subscription.cancel();
    });
  });
}
