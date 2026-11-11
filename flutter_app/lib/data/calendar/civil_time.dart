import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

abstract final class TimeZones {
  static bool _initialized = false;

  static void ensureInitialized() {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    _initialized = true;
  }

  static tz.Location location(String id) {
    ensureInitialized();
    return tz.getLocation(id);
  }
}

class CivilDate implements Comparable<CivilDate> {
  const CivilDate(this.year, this.month, this.day);

  factory CivilDate.of(DateTime dateTime) => CivilDate(dateTime.year, dateTime.month, dateTime.day);

  final int year;
  final int month;
  final int day;

  DateTime get _utcMidnight => DateTime.utc(year, month, day);

  CivilDate plusDays(int days) => CivilDate.of(DateTime.utc(year, month, day + days));

  int get weekday => _utcMidnight.weekday;

  DateTime toUtcDateTime() => _utcMidnight;

  int daysUntil(CivilDate other) => other._utcMidnight.difference(_utcMidnight).inDays;

  bool isBefore(CivilDate other) => compareTo(other) < 0;

  bool isAfter(CivilDate other) => compareTo(other) > 0;

  @override
  int compareTo(CivilDate other) => _utcMidnight.compareTo(other._utcMidnight);

  @override
  bool operator ==(Object other) =>
      other is CivilDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

DateTime toInstant(DateTime dateTime) =>
    DateTime.fromMicrosecondsSinceEpoch(dateTime.microsecondsSinceEpoch, isUtc: true);

DateTime inZone(DateTime instant, tz.Location? zone) =>
    zone == null ? instant.toLocal() : tz.TZDateTime.from(instant, zone);

CivilDate civilDateAt(DateTime instant, tz.Location? zone) => CivilDate.of(inZone(instant, zone));

DateTime instantAt(CivilDate date, tz.Location? zone, [int hour = 0, int minute = 0]) => toInstant(
      zone == null
          ? DateTime(date.year, date.month, date.day, hour, minute)
          : tz.TZDateTime(zone, date.year, date.month, date.day, hour, minute),
    );
