import 'package:davening/data/compass/kotel_compass.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('computeKotelDirection', () {
    test('New York great circle and rhumb line', () {
      final gc = computeKotelDirection(40.7128, -74.0060);
      expect(gc.method, CompassMethod.greatCircle);
      expect(gc.bearing, closeTo(54.06, 0.1));
      expect(gc.cardinalDirection, 'NE');
      expect(gc.distanceKm, closeTo(9169.6, 1.0));
      expect(gc.formattedDistance, '9,170 km');
      expect(gc.atKotel, isFalse);

      final rhumb = computeKotelDirection(
        40.7128,
        -74.0060,
        method: CompassMethod.rhumbLine,
      );
      expect(rhumb.method, CompassMethod.rhumbLine);
      expect(rhumb.bearing, closeTo(95.80, 0.1));
      expect(rhumb.cardinalDirection, 'E');
      expect(rhumb.distanceKm, closeTo(gc.distanceKm, 0.001));
    });

    test('Johannesburg great circle and rhumb line', () {
      final gc = computeKotelDirection(-26.2041, 28.0473);
      expect(gc.bearing, closeTo(7.17, 0.1));
      expect(gc.cardinalDirection, 'N');
      expect(gc.distanceKm, closeTo(6492.1, 1.0));
      expect(gc.formattedDistance, '6,492 km');

      final rhumb = computeKotelDirection(
        -26.2041,
        28.0473,
        method: CompassMethod.rhumbLine,
      );
      expect(rhumb.bearing, closeTo(6.75, 0.1));
      expect(rhumb.cardinalDirection, 'N');
    });

    test('London great circle and rhumb line', () {
      final gc = computeKotelDirection(51.5074, -0.1278);
      expect(gc.bearing, closeTo(113.59, 0.1));
      expect(gc.cardinalDirection, 'ESE');
      expect(gc.distanceKm, closeTo(3610.5, 1.0));

      final rhumb = computeKotelDirection(
        51.5074,
        -0.1278,
        method: CompassMethod.rhumbLine,
      );
      expect(rhumb.bearing, closeTo(127.10, 0.1));
      expect(rhumb.cardinalDirection, 'SE');
    });

    test('Sydney great circle and rhumb line', () {
      final gc = computeKotelDirection(-33.8688, 151.2093);
      expect(gc.bearing, closeTo(286.73, 0.1));
      expect(gc.cardinalDirection, 'WNW');
      expect(gc.distanceKm, closeTo(14128.2, 1.0));
      expect(gc.formattedDistance, '14,128 km');

      final rhumb = computeKotelDirection(
        -33.8688,
        151.2093,
        method: CompassMethod.rhumbLine,
      );
      expect(rhumb.bearing, closeTo(300.96, 0.1));
      expect(rhumb.cardinalDirection, 'WNW');
    });

    test('Tel Aviv great circle', () {
      final gc = computeKotelDirection(32.0853, 34.7818);
      expect(gc.bearing, closeTo(128.65, 0.1));
      expect(gc.cardinalDirection, 'SE');
      expect(gc.distanceKm, closeTo(54.8, 0.5));
      expect(gc.atKotel, isFalse);
    });

    test('at Kotel is marked atKotel and always aligned', () {
      final atExact = computeKotelDirection(kotelLatitude, kotelLongitude);
      expect(atExact.atKotel, isTrue);
      expect(atExact.distanceKm, closeTo(0.0, 1e-6));
      expect(atExact.isAligned(0.0), isTrue);
      expect(atExact.isAligned(180.0), isTrue);
      expect(atExact.isAligned(275.0), isTrue);

      final nearby = computeKotelDirection(31.7769, 35.2345);
      expect(nearby.atKotel, isTrue);
      expect(nearby.isAligned(200.0), isTrue);
    });
  });

  group('angle normalization and wraparound', () {
    test('normalizeDegrees keeps values in [0, 360)', () {
      expect(normalizeDegrees(0.0), 0.0);
      expect(normalizeDegrees(360.0), 0.0);
      expect(normalizeDegrees(-90.0), 270.0);
      expect(normalizeDegrees(725.0), 5.0);
      expect(normalizeDegrees(-360.0), 0.0);
    });

    test('shortestAngleDelta wraps cleanly across 0/360', () {
      expect(shortestAngleDelta(358.0, 2.0), closeTo(4.0, 1e-9));
      expect(shortestAngleDelta(2.0, 358.0), closeTo(-4.0, 1e-9));
      expect(shortestAngleDelta(10.0, 10.0), 0.0);
      expect(shortestAngleDelta(0.0, 180.0), 180.0);
      expect(shortestAngleDelta(180.0, 0.0), 180.0);
      expect(shortestAngleDelta(10.0, 191.0), closeTo(-179.0, 1e-9));
    });

    test('isAligned respects tolerance boundary and wraparound', () {
      const target = KotelTarget(
        bearing: 2.0,
        distanceKm: 100.0,
        method: CompassMethod.greatCircle,
        atKotel: false,
      );
      expect(target.relativeAngle(358.0), closeTo(4.0, 1e-9));
      expect(target.isAligned(358.0), isTrue);
      expect(target.isAligned(357.0), isTrue);
      expect(target.isAligned(7.0), isTrue);
      expect(target.isAligned(356.9), isFalse);
      expect(target.isAligned(7.1), isFalse);
    });
  });

  group('cardinalDirection and formattedDistance', () {
    test('cardinalDirection covers all 16 compass points', () {
      final expected = [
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
      for (var i = 0; i < expected.length; i++) {
        final target = KotelTarget(
          bearing: i * 22.5,
          distanceKm: 10.0,
          method: CompassMethod.greatCircle,
          atKotel: false,
        );
        expect(target.cardinalDirection, expected[i]);
      }

      const boundaryN = KotelTarget(
        bearing: 348.75,
        distanceKm: 10.0,
        method: CompassMethod.greatCircle,
        atKotel: false,
      );
      expect(boundaryN.cardinalDirection, 'N');
    });

    test('formattedDistance formats meters, tenths of km, and comma-grouped km', () {
      const subKm = KotelTarget(
        bearing: 0.0,
        distanceKm: 0.42,
        method: CompassMethod.greatCircle,
        atKotel: false,
      );
      expect(subKm.formattedDistance, '420 m');

      const medium = KotelTarget(
        bearing: 0.0,
        distanceKm: 12.44,
        method: CompassMethod.greatCircle,
        atKotel: false,
      );
      expect(medium.formattedDistance, '12.4 km');

      const large = KotelTarget(
        bearing: 0.0,
        distanceKm: 6496.4,
        method: CompassMethod.greatCircle,
        atKotel: false,
      );
      expect(large.formattedDistance, '6,496 km');
    });
  });
}
