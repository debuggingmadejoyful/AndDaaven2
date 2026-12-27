import 'package:timezone/timezone.dart' as tz;

import 'civil_time.dart';
import 'davening_location.dart';
import 'kosher_zmanim.dart';

enum Zman {
  alos('ALOS', 'Alos hashachar', 'Alos', 'עלות השחר'),
  misheyakir('MISHEYAKIR', 'Misheyakir', 'Misheyakir', 'משיכיר'),
  sunrise('SUNRISE', 'Sunrise (netz)', 'Sunrise', 'הנץ החמה'),
  shemaMga('SHEMA_MGA', 'Latest Shema (MGA)', 'Shema (MGA)', 'סוף זמן ק״ש מג״א'),
  shemaGra('SHEMA_GRA', 'Latest Shema (GRA)', 'Shema (GRA)', 'סוף זמן ק״ש גר״א'),
  tefillaMga('TEFILLA_MGA', 'Latest Tefilla (MGA)', 'Tefilla (MGA)', 'סוף זמן תפילה מג״א'),
  tefillaGra('TEFILLA_GRA', 'Latest Tefilla (GRA)', 'Tefilla (GRA)', 'סוף זמן תפילה גר״א'),
  chatzos('CHATZOS', 'Chatzos', 'Chatzos', 'חצות'),
  minchaGedola('MINCHA_GEDOLA', 'Mincha gedola', 'Mincha ged.', 'מנחה גדולה'),
  minchaKetana('MINCHA_KETANA', 'Mincha ketana', 'Mincha ket.', 'מנחה קטנה'),
  plagHamincha('PLAG_HAMINCHA', 'Plag hamincha', 'Plag', 'פלג המנחה'),
  sunset('SUNSET', 'Sunset (shkia)', 'Sunset', 'שקיעה'),
  tzeis('TZEIS', 'Tzeis hakochavim', 'Tzeis', 'צאת הכוכבים'),
  tzeis72('TZEIS_72', 'Tzeis (72 min)', 'Tzeis (72m)', 'צאת (ע״ב דקות)');

  const Zman(this.key, this.englishName, this.shortName, this.hebrewName);

  final String key;
  final String englishName;
  final String shortName;
  final String hebrewName;

  static const List<Zman> defaultHomeZmanim = [
    Zman.sunrise,
    Zman.shemaGra,
    Zman.tefillaGra,
    Zman.chatzos,
    Zman.sunset,
    Zman.tzeis,
  ];

  static Zman? fromKey(String? key) {
    for (final zman in values) {
      if (zman.key == key) return zman;
    }
    return null;
  }
}

class ZmanEntry {
  const ZmanEntry({required this.zman, required this.time, required this.formattedTime});

  final Zman zman;
  final DateTime? time;
  final String formattedTime;

  String get name => zman.englishName;

  String get hebrewName => zman.hebrewName;
}

class ZmanimTable {
  const ZmanimTable({required this.date, required this.civilDate, required this.entries});

  final CivilDate date;
  final String civilDate;
  final List<ZmanEntry> entries;
}

abstract final class ZmanimCalculator {
  static const String missingTime = '—';

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String formatCivilDate(CivilDate date) =>
      '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]} ${date.year}';

  static String civilDateLabel(DateTime now, tz.Location? zone) => formatCivilDate(civilDateAt(now, zone));

  static ZmanimTable tableFor(DaveningLocation location, DateTime now, {bool use24Hour = true}) {
    final date = civilDateAt(now, location.timeZone);
    return tableForDate(location, date, use24Hour: use24Hour);
  }

  static ZmanimTable tableForDate(DaveningLocation location, CivilDate date, {bool use24Hour = true}) =>
      ZmanimTable(
        date: date,
        civilDate: formatCivilDate(date),
        entries: entriesFor(location, date, use24Hour: use24Hour),
      );

  static int? nextZmanIndex(ZmanimTable table, DateTime now) {
    for (var i = 0; i < table.entries.length; i++) {
      final time = table.entries[i].time;
      if (time != null && time.isAfter(now)) return i;
    }
    return null;
  }

  static List<ZmanEntry> entriesFor(DaveningLocation location, CivilDate date, {bool use24Hour = true}) {
    final calendar = KosherZmanim(location, date);
    final times = <Zman, DateTime?>{
      Zman.alos: calendar.alosHashachar,
      Zman.misheyakir: calendar.misheyakir11Point5Degrees,
      Zman.sunrise: calendar.sunrise,
      Zman.shemaMga: calendar.sofZmanShmaMga,
      Zman.shemaGra: calendar.sofZmanShmaGra,
      Zman.tefillaMga: calendar.sofZmanTfilaMga,
      Zman.tefillaGra: calendar.sofZmanTfilaGra,
      Zman.chatzos: calendar.chatzos,
      Zman.minchaGedola: calendar.minchaGedola,
      Zman.minchaKetana: calendar.minchaKetana,
      Zman.plagHamincha: calendar.plagHamincha,
      Zman.sunset: calendar.sunset,
      Zman.tzeis: calendar.tzais,
      Zman.tzeis72: calendar.tzais72,
    };
    return [
      for (final zman in Zman.values)
        ZmanEntry(
          zman: zman,
          time: times[zman],
          formattedTime: formatTime(times[zman], location.timeZone, use24Hour: use24Hour),
        ),
    ];
  }

  static String formatTime(DateTime? time, tz.Location? zone, {bool use24Hour = true}) {
    if (time == null) return missingTime;
    final local = inZone(time, zone);
    final minute = local.minute.toString().padLeft(2, '0');
    if (use24Hour) {
      return '${local.hour.toString().padLeft(2, '0')}:$minute';
    }
    final period = local.hour < 12 ? 'AM' : 'PM';
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    return '$hour12:$minute $period';
  }
}
