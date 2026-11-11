import 'dart:async';

import 'package:kosher_dart/kosher_dart.dart';
import 'package:timezone/timezone.dart' as tz;

import 'civil_time.dart';
import 'davening_location.dart';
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
  });

  final KosherJavaJewishCalendar jewishCalendar;
  final CivilDate gregorianDate;
  final String hebrewDate;
  final String englishDate;
  final String parsha;
  final bool inIsrael;
  final DaveningLocation? location;
  final DateTime nextRolloverAt;

  bool get usesFallbackRollover => location == null;

  @override
  bool operator ==(Object other) =>
      other is LiturgicalDay &&
      other.gregorianDate == gregorianDate &&
      other.inIsrael == inIsrael &&
      other.location == location &&
      other.nextRolloverAt == nextRolloverAt;

  @override
  int get hashCode => Object.hash(gregorianDate, inIsrael, location, nextRolloverAt);
}

class LiturgicalDateResult {
  const LiturgicalDateResult(this.gregorianDate, this.nextRolloverAt);

  final CivilDate gregorianDate;
  final DateTime nextRolloverAt;
}

class JewishDateProvider {
  JewishDateProvider({DateTime Function()? clock, this.fallbackZone}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final tz.Location? fallbackZone;

  static const int fallbackRolloverHour = 18;
  static const int fallbackRolloverMinute = 0;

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
      final nextMidnight = instantAt(civilDateAt(now, zone).plusDays(1), zone);
      final nextChange = day.nextRolloverAt.isBefore(nextMidnight) ? day.nextRolloverAt : nextMidnight;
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
    final todayRollover = rolloverInstant(civilToday, location, zone);
    if (now.isBefore(todayRollover)) {
      return LiturgicalDateResult(civilToday, todayRollover);
    }
    final tomorrow = civilToday.plusDays(1);
    return LiturgicalDateResult(tomorrow, rolloverInstant(tomorrow, location, zone));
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
}
