import 'dart:math' as math;

import 'package:timezone/timezone.dart' as tz;

import 'civil_time.dart';
import 'davening_location.dart';

enum SolarEvent { sunrise, sunset, noon }

abstract final class NoaaCalculator {
  static const double geometricZenith = 90;
  static const double _julianDayJan1st2000 = 2451545.0;
  static const double _julianDaysPerCentury = 36525.0;
  static const double _refraction = 34 / 60;
  static const double _solarRadius = 16 / 60;
  static const double _earthRadiusKm = 6356.9;

  static double _toRadians(double degrees) => degrees * math.pi / 180;

  static double _toDegrees(double radians) => radians * 180 / math.pi;

  static double elevationAdjustment(double elevation) =>
      _toDegrees(math.acos(_earthRadiusKm / (_earthRadiusKm + (elevation / 1000))));

  static double adjustZenith(double zenith, double elevation) {
    if (zenith != geometricZenith) return zenith;
    return zenith + _solarRadius + _refraction + elevationAdjustment(elevation);
  }

  static double utcSunrise(CivilDate date, double latitude, double longitude, double elevation, double zenith) {
    final adjustedZenith = adjustZenith(zenith, elevation);
    final minutes = _sunRiseSetUtc(_julianDay(date), latitude, -longitude, adjustedZenith, SolarEvent.sunrise);
    return _normalizeHours(minutes / 60);
  }

  static double utcSunset(CivilDate date, double latitude, double longitude, double elevation, double zenith) {
    final adjustedZenith = adjustZenith(zenith, elevation);
    final minutes = _sunRiseSetUtc(_julianDay(date), latitude, -longitude, adjustedZenith, SolarEvent.sunset);
    return _normalizeHours(minutes / 60);
  }

  static double utcNoon(CivilDate date, double longitude) =>
      _normalizeHours(_solarNoonUtc(_julianDay(date), -longitude) / 60);

  static double _normalizeHours(double hours) => hours > 0 ? hours.remainder(24) : hours.remainder(24) + 24;

  static double _julianDay(CivilDate date) {
    var year = date.year;
    var month = date.month;
    if (month <= 2) {
      year -= 1;
      month += 12;
    }
    final a = year ~/ 100;
    final b = 2 - a + a ~/ 4;
    return (365.25 * (year + 4716)).floorToDouble() +
        (30.6001 * (month + 1)).floorToDouble() +
        date.day +
        b -
        1524.5;
  }

  static double _julianCenturies(double julianDay) => (julianDay - _julianDayJan1st2000) / _julianDaysPerCentury;

  static double _sunGeometricMeanLongitude(double t) {
    var longitude = 280.46646 + t * (36000.76983 + 0.0003032 * t);
    longitude = longitude % 360.0;
    if (longitude < 0.0) longitude += 360.0;
    return longitude;
  }

  static double _sunGeometricMeanAnomaly(double t) => 357.52911 + t * (35999.05029 - 0.0001537 * t);

  static double _earthOrbitEccentricity(double t) => 0.016708634 - t * (0.000042037 + 0.0000001267 * t);

  static double _sunEquationOfCenter(double t) {
    final m = _toRadians(_sunGeometricMeanAnomaly(t));
    return math.sin(m) * (1.914602 - t * (0.004817 + 0.000014 * t)) +
        math.sin(m + m) * (0.019993 - 0.000101 * t) +
        math.sin(m + m + m) * 0.000289;
  }

  static double _sunTrueLongitude(double t) => _sunGeometricMeanLongitude(t) + _sunEquationOfCenter(t);

  static double _sunApparentLongitude(double t) {
    final omega = 125.04 - 1934.136 * t;
    return _sunTrueLongitude(t) - 0.00569 - 0.00478 * math.sin(_toRadians(omega));
  }

  static double _meanObliquityOfEcliptic(double t) {
    final seconds = 21.448 - t * (46.8150 + t * (0.00059 - t * 0.001813));
    return 23.0 + (26.0 + (seconds / 60.0)) / 60.0;
  }

  static double _obliquityCorrection(double t) {
    final omega = 125.04 - 1934.136 * t;
    return _meanObliquityOfEcliptic(t) + 0.00256 * math.cos(_toRadians(omega));
  }

  static double _sunDeclination(double t) {
    final sint = math.sin(_toRadians(_obliquityCorrection(t))) * math.sin(_toRadians(_sunApparentLongitude(t)));
    return _toDegrees(math.asin(sint));
  }

  static double _equationOfTime(double t) {
    final epsilon = _obliquityCorrection(t);
    final geomMeanLongSun = _sunGeometricMeanLongitude(t);
    final eccentricity = _earthOrbitEccentricity(t);
    final geomMeanAnomalySun = _sunGeometricMeanAnomaly(t);
    var y = math.tan(_toRadians(epsilon) / 2.0);
    y *= y;
    final sin2l0 = math.sin(2.0 * _toRadians(geomMeanLongSun));
    final sinm = math.sin(_toRadians(geomMeanAnomalySun));
    final cos2l0 = math.cos(2.0 * _toRadians(geomMeanLongSun));
    final sin4l0 = math.sin(4.0 * _toRadians(geomMeanLongSun));
    final sin2m = math.sin(2.0 * _toRadians(geomMeanAnomalySun));
    final equationOfTime = y * sin2l0 -
        2.0 * eccentricity * sinm +
        4.0 * eccentricity * y * sinm * cos2l0 -
        0.5 * y * y * sin4l0 -
        1.25 * eccentricity * eccentricity * sin2m;
    return _toDegrees(equationOfTime) * 4.0;
  }

  static double _sunHourAngle(double latitude, double solarDeclination, double zenith, SolarEvent event) {
    final latRad = _toRadians(latitude);
    final sdRad = _toRadians(solarDeclination);
    final hourAngle = math.acos(
      math.cos(_toRadians(zenith)) / (math.cos(latRad) * math.cos(sdRad)) - math.tan(latRad) * math.tan(sdRad),
    );
    return event == SolarEvent.sunset ? -hourAngle : hourAngle;
  }

  static double _solarNoonUtc(double julianDay, double longitude) {
    final tnoon = _julianCenturies(julianDay + longitude / 360.0);
    var equationOfTime = _equationOfTime(tnoon);
    final solarNoonUtc = (longitude * 4) - equationOfTime;
    final newt = _julianCenturies(julianDay + solarNoonUtc / 1440.0);
    equationOfTime = _equationOfTime(newt);
    return 720 + (longitude * 4) - equationOfTime;
  }

  static double _sunRiseSetUtc(
    double julianDay,
    double latitude,
    double longitude,
    double zenith,
    SolarEvent event,
  ) {
    final noonMinutes = _solarNoonUtc(julianDay, longitude);
    final tnoon = _julianCenturies(julianDay + noonMinutes / 1440.0);
    var equationOfTime = _equationOfTime(tnoon);
    var solarDeclination = _sunDeclination(tnoon);
    var hourAngle = _sunHourAngle(latitude, solarDeclination, zenith, event);
    var delta = longitude - _toDegrees(hourAngle);
    var timeUtc = 720 + 4 * delta - equationOfTime;
    final newt = _julianCenturies(julianDay + timeUtc / 1440.0);
    equationOfTime = _equationOfTime(newt);
    solarDeclination = _sunDeclination(newt);
    hourAngle = _sunHourAngle(latitude, solarDeclination, zenith, event);
    delta = longitude - _toDegrees(hourAngle);
    timeUtc = 720 + 4 * delta - equationOfTime;
    return timeUtc;
  }
}

class KosherZmanim {
  KosherZmanim(this.location, this.date)
      : _elevation = math.max(0, location.elevationMeters),
        _calculationDate = _adjustedDate(location, date);

  static const double _minuteMillis = 60 * 1000;
  static const double zenith16Point1 = NoaaCalculator.geometricZenith + 16.1;
  static const double zenith11Point5 = NoaaCalculator.geometricZenith + 11.5;
  static const double zenith8Point5 = NoaaCalculator.geometricZenith + 8.5;

  final DaveningLocation location;
  final CivilDate date;
  final double _elevation;
  final CivilDate _calculationDate;

  static CivilDate _adjustedDate(DaveningLocation location, CivilDate date) {
    final zone = location.timeZone;
    final offset = zone == null
        ? DateTime(date.year, date.month, date.day).timeZoneOffset
        : tz.TZDateTime(zone, date.year, date.month, date.day).timeZoneOffset;
    final localHoursOffset = (location.longitude * 4 * _minuteMillis - offset.inMilliseconds) / (_minuteMillis * 60);
    if (localHoursOffset >= 20) return date.plusDays(1);
    if (localHoursOffset <= -20) return date.plusDays(-1);
    return date;
  }

  DateTime? _dateFromTime(double time, SolarEvent event) {
    if (time.isNaN) return null;
    var calculated = time;
    final hours = calculated.truncate();
    calculated -= hours;
    calculated *= 60;
    final minutes = calculated.truncate();
    calculated -= minutes;
    calculated *= 60;
    final seconds = calculated.truncate();
    calculated -= seconds;
    var day = _calculationDate;
    final localTimeHours = location.longitude.truncate() ~/ 15;
    if (event == SolarEvent.sunrise && localTimeHours + hours > 18) {
      day = day.plusDays(-1);
    } else if (event == SolarEvent.sunset && localTimeHours + hours < 6) {
      day = day.plusDays(1);
    }
    return DateTime.utc(day.year, day.month, day.day, hours, minutes, seconds, (calculated * 1000).truncate());
  }

  static DateTime? _offset(DateTime? time, double offsetMillis) =>
      time?.add(Duration(milliseconds: offsetMillis.truncate()));

  static DateTime? _shaahZmanisBased(DateTime? start, DateTime? end, double hours) {
    if (start == null || end == null) return null;
    final shaahZmanis = (end.millisecondsSinceEpoch - start.millisecondsSinceEpoch) ~/ 12;
    return _offset(start, shaahZmanis * hours);
  }

  DateTime? _sunriseAt(double zenith, {required bool adjustForElevation}) => _dateFromTime(
        NoaaCalculator.utcSunrise(
          _calculationDate,
          location.latitude,
          location.longitude,
          adjustForElevation ? _elevation : 0,
          zenith,
        ),
        SolarEvent.sunrise,
      );

  DateTime? _sunsetAt(double zenith, {required bool adjustForElevation}) => _dateFromTime(
        NoaaCalculator.utcSunset(
          _calculationDate,
          location.latitude,
          location.longitude,
          adjustForElevation ? _elevation : 0,
          zenith,
        ),
        SolarEvent.sunset,
      );

  DateTime? get sunrise => _sunriseAt(NoaaCalculator.geometricZenith, adjustForElevation: true);

  DateTime? get sunset => _sunsetAt(NoaaCalculator.geometricZenith, adjustForElevation: true);

  DateTime? get seaLevelSunrise => _sunriseAt(NoaaCalculator.geometricZenith, adjustForElevation: false);

  DateTime? get seaLevelSunset => _sunsetAt(NoaaCalculator.geometricZenith, adjustForElevation: false);

  DateTime? get alosHashachar => _sunriseAt(zenith16Point1, adjustForElevation: true);

  DateTime? get misheyakir11Point5Degrees => _sunriseAt(zenith11Point5, adjustForElevation: true);

  DateTime? get alos72 => _offset(seaLevelSunrise, -72 * _minuteMillis);

  DateTime? get tzais => _sunsetAt(zenith8Point5, adjustForElevation: true);

  DateTime? get tzais72 => _offset(seaLevelSunset, 72 * _minuteMillis);

  DateTime? get sofZmanShmaMga => _shaahZmanisBased(alos72, tzais72, 3);

  DateTime? get sofZmanShmaGra => _shaahZmanisBased(seaLevelSunrise, seaLevelSunset, 3);

  DateTime? get sofZmanTfilaMga => _shaahZmanisBased(alos72, tzais72, 4);

  DateTime? get sofZmanTfilaGra => _shaahZmanisBased(seaLevelSunrise, seaLevelSunset, 4);

  DateTime? get chatzos =>
      _dateFromTime(NoaaCalculator.utcNoon(_calculationDate, location.longitude), SolarEvent.noon);

  DateTime? get minchaGedola => _shaahZmanisBased(seaLevelSunrise, seaLevelSunset, 6.5);

  DateTime? get minchaKetana => _shaahZmanisBased(seaLevelSunrise, seaLevelSunset, 9.5);

  DateTime? get plagHamincha => _shaahZmanisBased(seaLevelSunrise, seaLevelSunset, 10.75);
}
