import 'package:flutter/services.dart';

class CompassReading {
  const CompassReading({
    required this.heading,
    required this.isTrueNorth,
    this.accuracy,
    this.needsCalibration = false,
  });

  final double heading;
  final bool isTrueNorth;
  final double? accuracy;
  final bool needsCalibration;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompassReading &&
          runtimeType == other.runtimeType &&
          heading == other.heading &&
          isTrueNorth == other.isTrueNorth &&
          accuracy == other.accuracy &&
          needsCalibration == other.needsCalibration;

  @override
  int get hashCode =>
      Object.hash(heading, isTrueNorth, accuracy, needsCalibration);
}

sealed class CompassState {
  const CompassState();
}

final class CompassWaiting extends CompassState {
  const CompassWaiting();
}

final class CompassUnavailable extends CompassState {
  const CompassUnavailable();
}

final class CompassActive extends CompassState {
  const CompassActive(this.reading);

  final CompassReading reading;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompassActive &&
          runtimeType == other.runtimeType &&
          reading == other.reading;

  @override
  int get hashCode => reading.hashCode;
}

abstract interface class CompassSensorSource {
  Stream<CompassState> watch({double? latitude, double? longitude});
}

class MethodChannelCompassSource implements CompassSensorSource {
  const MethodChannelCompassSource([
    this._channel = const EventChannel('davening/compass'),
  ]);

  final EventChannel _channel;

  @override
  Stream<CompassState> watch({double? latitude, double? longitude}) async* {
    final args = (latitude != null && longitude != null)
        ? <String, double>{'lat': latitude, 'lon': longitude}
        : null;
    try {
      await for (final event in _channel.receiveBroadcastStream(args)) {
        if (event is! Map) continue;
        final available = event['available'] as bool? ?? true;
        if (!available) {
          yield const CompassUnavailable();
          continue;
        }
        final rawHeading = event['heading'];
        if (rawHeading is! num) continue;
        final isTrueNorth = event['isTrueNorth'] as bool? ?? false;
        final accuracy = (event['accuracy'] as num?)?.toDouble();
        final needsCalibration = event['needsCalibration'] as bool? ?? false;
        yield CompassActive(
          CompassReading(
            heading: rawHeading.toDouble(),
            isTrueNorth: isTrueNorth,
            accuracy: accuracy,
            needsCalibration: needsCalibration,
          ),
        );
      }
    } on MissingPluginException {
      yield const CompassUnavailable();
    } on PlatformException {
      yield const CompassUnavailable();
    }
  }
}
