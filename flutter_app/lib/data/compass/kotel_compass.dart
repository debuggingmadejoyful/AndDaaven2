import 'dart:math' as math;

const double kotelLatitude = 31.7767;
const double kotelLongitude = 35.2345;
const double alignmentToleranceDegrees = 5.0;
const double atKotelRadiusKm = 0.05;
const double _earthRadiusKm = 6371.0088;

const List<String> _cardinalPoints = [
  'N',
  'NNE',
  'NE',
  'ENE',
  'E',
  'ESE',
  'SE',
  'SSE',
  'S',
  'SSW',
  'SW',
  'WSW',
  'W',
  'WNW',
  'NW',
  'NNW',
];

enum CompassMethod {
  greatCircle('Great circle'),
  rhumbLine('Rhumb line');

  const CompassMethod(this.displayName);

  final String displayName;
}

class KotelTarget {
  const KotelTarget({
    required this.bearing,
    required this.distanceKm,
    required this.method,
    required this.atKotel,
  });

  final double bearing;
  final double distanceKm;
  final CompassMethod method;
  final bool atKotel;

  String get cardinalDirection {
    final index = ((normalizeDegrees(bearing) + 11.25) ~/ 22.5) % 16;
    return _cardinalPoints[index];
  }

  String get formattedDistance {
    if (distanceKm < 1.0) {
      final meters = (distanceKm * 1000.0).round();
      if (meters < 1000) {
        return '$meters m';
      }
    }
    if (distanceKm < 100.0) {
      return '${distanceKm.toStringAsFixed(1)} km';
    }
    return '${_formatWithCommas(distanceKm.round())} km';
  }

  double relativeAngle(double deviceHeading) =>
      shortestAngleDelta(deviceHeading, bearing);

  bool isAligned(double deviceHeading) =>
      atKotel || relativeAngle(deviceHeading).abs() <= alignmentToleranceDegrees;
}

KotelTarget computeKotelDirection(
  double latitude,
  double longitude, {
  CompassMethod method = CompassMethod.greatCircle,
}) {
  final lat1 = _toRadians(latitude);
  final lon1 = _toRadians(longitude);
  final lat2 = _toRadians(kotelLatitude);
  final lon2 = _toRadians(kotelLongitude);

  final dLat = lat2 - lat1;
  final dLon = lon2 - lon1;

  final sinDLat = math.sin(dLat / 2.0);
  final sinDLon = math.sin(dLon / 2.0);
  final a = sinDLat * sinDLat +
      math.cos(lat1) * math.cos(lat2) * sinDLon * sinDLon;
  final c = 2.0 * math.atan2(math.sqrt(a), math.sqrt(math.max(0.0, 1.0 - a)));
  final distanceKm = _earthRadiusKm * c;

  final double bearingRad;
  switch (method) {
    case CompassMethod.greatCircle:
      final y = math.sin(dLon) * math.cos(lat2);
      final x = math.cos(lat1) * math.sin(lat2) -
          math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
      bearingRad = math.atan2(y, x);
    case CompassMethod.rhumbLine:
      var rhumbDLon = dLon;
      if (rhumbDLon.abs() > math.pi) {
        rhumbDLon = rhumbDLon > 0
            ? -(2.0 * math.pi - rhumbDLon)
            : (2.0 * math.pi + rhumbDLon);
      }
      final dPhi = math.log(
        math.tan(lat2 / 2.0 + math.pi / 4.0) /
            math.tan(lat1 / 2.0 + math.pi / 4.0),
      );
      bearingRad = math.atan2(rhumbDLon, dPhi);
  }

  return KotelTarget(
    bearing: normalizeDegrees(_toDegrees(bearingRad)),
    distanceKm: distanceKm,
    method: method,
    atKotel: distanceKm <= atKotelRadiusKm,
  );
}

double normalizeDegrees(double degrees) {
  var mod = degrees % 360.0;
  if (mod < 0) mod += 360.0;
  if (mod >= 360.0 || mod == 0.0) return 0.0;
  return mod;
}

double shortestAngleDelta(double fromDegrees, double toDegrees) {
  final diff = normalizeDegrees(toDegrees - fromDegrees);
  return diff > 180.0 ? diff - 360.0 : diff;
}

double _toRadians(double degrees) => degrees * math.pi / 180.0;

double _toDegrees(double radians) => radians * 180.0 / math.pi;

String _formatWithCommas(int value) {
  final str = value.toString();
  if (str.length <= 3) return str;
  final buffer = StringBuffer();
  final remainder = str.length % 3;
  if (remainder > 0) {
    buffer.write(str.substring(0, remainder));
    if (str.length > remainder) buffer.write(',');
  }
  for (var i = remainder; i < str.length; i += 3) {
    if (i > remainder) buffer.write(',');
    buffer.write(str.substring(i, i + 3));
  }
  return buffer.toString();
}
