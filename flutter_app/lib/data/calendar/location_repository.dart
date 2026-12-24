import 'package:geolocator/geolocator.dart';

import 'city_preset.dart';
import 'davening_location.dart';

class DeviceCoordinates {
  const DeviceCoordinates(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

abstract interface class DeviceLocationSource {
  Future<bool> hasPermission();

  Future<bool> requestPermission();

  Future<DeviceCoordinates?> lastKnown();

  Future<DeviceCoordinates?> currentPosition();
}

class GeolocatorDeviceLocationSource implements DeviceLocationSource {
  const GeolocatorDeviceLocationSource();

  static bool _granted(LocationPermission permission) =>
      permission == LocationPermission.always || permission == LocationPermission.whileInUse;

  @override
  Future<bool> hasPermission() async {
    try {
      return _granted(await Geolocator.checkPermission());
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      return _granted(await Geolocator.requestPermission());
    } catch (_) {
      return false;
    }
  }

  @override
  Future<DeviceCoordinates?> lastKnown() async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      if (position == null) return null;
      return DeviceCoordinates(position.latitude, position.longitude);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<DeviceCoordinates?> currentPosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return DeviceCoordinates(position.latitude, position.longitude);
    } catch (_) {
      return null;
    }
  }
}

class LocationRepository {
  const LocationRepository({this.deviceSource = const GeolocatorDeviceLocationSource()});

  final DeviceLocationSource deviceSource;

  static const String deviceLocationDescription = 'Device location';

  Future<DaveningLocation?> resolve(String manualCityId) async {
    final city = CityPreset.fromId(manualCityId);
    if (city != null) return city.toLocation();
    return deviceLocation();
  }

  Future<bool> hasLocationPermission() => deviceSource.hasPermission();

  Future<bool> requestLocationPermission() => deviceSource.requestPermission();

  Future<DaveningLocation?> deviceLocation() async {
    if (!await deviceSource.hasPermission()) return null;
    final coordinates = await deviceSource.lastKnown() ?? await deviceSource.currentPosition();
    if (coordinates == null) return null;
    return DaveningLocation(
      description: deviceLocationDescription,
      latitude: coordinates.latitude,
      longitude: coordinates.longitude,
      elevationMeters: 0,
      timeZone: null,
      inIsrael: isInIsrael(coordinates.latitude, coordinates.longitude),
    );
  }

  static bool isInIsrael(double latitude, double longitude) =>
      (latitude >= 29.45 && latitude <= 33.35 && longitude >= 34.2 && longitude <= 35.7) ||
      (latitude >= 32.6 && latitude <= 33.35 && longitude >= 35.5 && longitude <= 35.95);
}
