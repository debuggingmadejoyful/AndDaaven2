import 'package:davening/app.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/location_repository.dart';
import 'package:davening/data/changelog/changelog.dart';
import 'package:davening/data/compass/compass_sensor.dart';
import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/providers.dart';
import 'package:davening/data/tefilla/tefilla_repository.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:davening/ui/navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/disk_asset_bundle.dart';

class UnavailableCompassSource implements CompassSensorSource {
  @override
  Stream<CompassState> watch({double? latitude, double? longitude}) =>
      Stream.value(const CompassUnavailable());
}

class NoDeviceLocation implements DeviceLocationSource {
  int permissionRequests = 0;

  @override
  Future<bool> hasPermission() async => false;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return false;
  }

  @override
  Future<DeviceCoordinates?> lastKnown() async => null;

  @override
  Future<DeviceCoordinates?> currentPosition() async => null;
}

class RouteStackObserver extends NavigatorObserver {
  final List<Route<dynamic>> stack = [];

  List<String?> get names => [for (final route in stack) route.settings.name];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => stack.add(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => stack.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => stack.remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : stack.indexOf(oldRoute);
    if (index >= 0 && newRoute != null) stack[index] = newRoute;
  }
}

Widget fakeTefillaScreen(TefillaType type) => Scaffold(
      appBar: AppBar(title: Text('Fake ${type.englishName}')),
    );

Future<PreferencesRepository> preferencesWith(Map<String, Object> values) async {
  final defaults = <String, Object>{
    if (values['onboarding_done'] == true && !values.containsKey(PreferenceKeys.lastSeenChangelogVersion))
      PreferenceKeys.lastSeenChangelogVersion: currentChangelogVersion,
  };
  SharedPreferences.setMockInitialValues({...defaults, ...values});
  return PreferencesRepository.load();
}

Future<void> pumpApp(
  WidgetTester tester,
  PreferencesRepository preferences, {
  RouteStackObserver? observer,
  NoDeviceLocation? device,
}) async {
  TimeZones.ensureInitialized();
  final now = DateTime.utc(2026, 11, 11, 10);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(preferences),
        tefillaRepositoryProvider.overrideWithValue(
          TefillaRepository(bundle: DiskAssetBundle('test/fixtures'), basePath: 'texts'),
        ),
        locationRepositoryProvider.overrideWithValue(LocationRepository(deviceSource: device ?? NoDeviceLocation())),
        compassSourceProvider.overrideWithValue(UnavailableCompassSource()),
        clockProvider.overrideWithValue(() => now),
        tefillaScreenBuilderProvider.overrideWithValue(fakeTefillaScreen),
      ],
      child: DaveningApp(navigatorObservers: [?observer]),
    ),
  );
  await settleApp(tester);
}

Future<void> settleApp(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
  }
  await tester.pumpAndSettle();
}

Future<void> tapNavTab(WidgetTester tester, String keyName) async {
  await tester.tap(find.byKey(ValueKey(keyName)));
  await settleApp(tester);
}
