import 'dart:async';

import 'package:timezone/timezone.dart' as tz;

import 'civil_time.dart';
import 'davening_location.dart';
import 'hebrew_calendar.dart';
import 'israel_mode.dart';
import 'kosher_support.dart';
import 'kosher_zmanim.dart';

class LiturgicalDay {
  const LiturgicalDay({
    required this.jewishCalendar,
    required this.gregorianDate,
    required this.hebrewDate,
    required this.englishDate,
    required this.parsha,
    required this.inIsrael,
    required this.location,
    required this.nextRolloverAt,
    this.isNight = false,
  });

  final KosherJavaJewishCalendar jewishCalendar;
  final CivilDate gregorianDate;
  final String hebrewDate;
  final String englishDate;
  final String parsha;
  final bool inIsrael;
  final DaveningLocation? location;
  final DateTime nextRolloverAt;
  final bool isNight;

  bool get usesFallbackRollover => location == null;

  @override
  bool operator ==(Object other) =>
      other is LiturgicalDay &&
      other.gregorianDate == gregorianDate &&
      other.inIsrael == inIsrael &&
      other.location == location &&
      other.nextRolloverAt == nextRolloverAt &&
      other.isNight == isNight;

  @override
  int get hashCode => Object.hash(gregorianDate, inIsrael, location, nextRolloverAt, isNight);
}

class LiturgicalDateResult {
  const LiturgicalDateResult(this.gregorianDate, this.nextRolloverAt, {this.isNight = false});

  final CivilDate gregorianDate;
  final DateTime nextRolloverAt;
  final bool isNight;
}

class JewishDateProvider {
  JewishDateProvider({DateTime Function()? clock, this.fallbackZone}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final tz.Location? fallbackZone;

  static const int fallbackRolloverHour = 18;
  static const int fallbackRolloverMinute = 0;
  static const int fallbackDawnHour = 5;
  static const int fallbackDawnMinute = 0;

  LiturgicalDay today(DaveningLocation? location, IsraelMode mode) =>
      liturgicalDay(toInstant(_clock()), location, mode, fallbackZone);

  Stream<LiturgicalDay> watch(DaveningLocation? location, IsraelMode mode) {
    Timer? timer;
    late final StreamController<LiturgicalDay> controller;

    void tick() {
      if (controller.isClosed) return;
      final day = today(location, mode);
      controller.add(day);
      final zone = location?.timeZone ?? fallbackZone;
      final now = toInstant(_clock());
      final civilToday = civilDateAt(now, zone);
      final nextMidnight = instantAt(civilToday.plusDays(1), zone);
      var nextChange = day.nextRolloverAt.isBefore(nextMidnight) ? day.nextRolloverAt : nextMidnight;
      final todayDawn = dawnInstant(civilToday, location, zone);
      if (now.isBefore(todayDawn) && todayDawn.isBefore(nextChange)) {
        nextChange = todayDawn;
      }
      var wait = nextChange.difference(now) + const Duration(seconds: 1);
      if (wait < const Duration(seconds: 1)) wait = const Duration(seconds: 1);
      timer = Timer(wait, tick);
    }

    controller = StreamController<LiturgicalDay>(
      onListen: tick,
      onCancel: () => timer?.cancel(),
    );
    return controller.stream;
  }

  static bool resolveInIsrael(IsraelMode mode, DaveningLocation? location) => switch (mode) {
        IsraelMode.auto => location?.inIsrael ?? false,
        IsraelMode.israel => true,
        IsraelMode.diaspora => false,
      };

  static LiturgicalDateResult liturgicalDate(
    DateTime now,
    DaveningLocation? location,
    tz.Location? fallbackZone,
  ) {
    final zone = location?.timeZone ?? fallbackZone;
    final civilToday = civilDateAt(now, zone);
    final todayDawn = dawnInstant(civilToday, location, zone);
    final todayRollover = rolloverInstant(civilToday, location, zone);
    if (!now.isBefore(todayRollover)) {
      final tomorrow = civilToday.plusDays(1);
      return LiturgicalDateResult(tomorrow, rolloverInstant(tomorrow, location, zone), isNight: true);
    }
    if (now.isBefore(todayDawn)) {
      return LiturgicalDateResult(civilToday, todayRollover, isNight: true);
    }
    return LiturgicalDateResult(civilToday, todayRollover, isNight: false);
  }

  static LiturgicalDay liturgicalDay(
    DateTime now,
    DaveningLocation? location,
    IsraelMode mode,
    tz.Location? fallbackZone,
  ) {
    final result = liturgicalDate(now, location, fallbackZone);
    final inIsrael = resolveInIsrael(mode, location);
    final jewishCalendar = jewishCalendarFor(result.gregorianDate, inIsrael: inIsrael);
    final englishFormatter = HebrewDateFormatter();
    return LiturgicalDay(
      jewishCalendar: jewishCalendar,
      gregorianDate: result.gregorianDate,
      hebrewDate: formatHebrewDate(jewishCalendar),
      englishDate: formatEnglishDate(jewishCalendar),
      parsha: englishFormatter.formatParsha(upcomingShabbat(result.gregorianDate, inIsrael)),
      inIsrael: inIsrael,
      location: location,
      nextRolloverAt: result.nextRolloverAt,
      isNight: result.isNight,
    );
  }

  static String formatHebrewDate(JewishDate jewishDate) => hebrewFormatter().format(jewishDate);

  static String formatEnglishDate(JewishDate jewishDate) =>
      '${jewishDate.getJewishDayOfMonth()} ${HebrewDateFormatter().formatMonth(jewishDate)} ${jewishDate.getJewishYear()}';

  static JewishCalendar upcomingShabbat(CivilDate date, bool inIsrael) {
    final shabbat = jewishCalendarFor(date, inIsrael: inIsrael);
    while (shabbat.getDayOfWeek() != JewishDate.saturday) {
      shabbat.forward(Calendar.DATE, 1);
    }
    return shabbat;
  }

  static DateTime rolloverInstant(CivilDate date, DaveningLocation? location, tz.Location? zone) {
    if (location != null) {
      final sunset = KosherZmanim(location, date).sunset;
      if (sunset != null) return sunset;
    }
    return instantAt(date, zone, fallbackRolloverHour, fallbackRolloverMinute);
  }

  static DateTime dawnInstant(CivilDate date, DaveningLocation? location, tz.Location? zone) {
    if (location != null) {
      final dawn = KosherZmanim(location, date).alosHashachar;
      if (dawn != null) return dawn;
    }
    return instantAt(date, zone, fallbackDawnHour, fallbackDawnMinute);
  }
}
