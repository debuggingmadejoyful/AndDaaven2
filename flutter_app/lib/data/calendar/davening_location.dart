import 'package:timezone/timezone.dart' as tz;

import 'city_preset.dart';

class DaveningLocation {
  const DaveningLocation({
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.elevationMeters,
    required this.timeZone,
    required this.inIsrael,
    this.cityPreset,
  });

  final String description;
  final double latitude;
  final double longitude;
  final double elevationMeters;
  final tz.Location? timeZone;
  final bool inIsrael;
  final CityPreset? cityPreset;

  bool get usesDeviceTimeZone => timeZone == null;

  @override
  bool operator ==(Object other) =>
      other is DaveningLocation &&
      other.description == description &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.elevationMeters == elevationMeters &&
      other.timeZone?.name == timeZone?.name &&
      other.inIsrael == inIsrael &&
      other.cityPreset == cityPreset;

  @override
  int get hashCode =>
      Object.hash(description, latitude, longitude, elevationMeters, timeZone?.name, inIsrael, cityPreset);
}
