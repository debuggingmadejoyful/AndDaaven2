import 'dart:async';

import 'package:davening/app.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/location_repository.dart';
import 'package:davening/data/compass/compass_sensor.dart';
import 'package:davening/data/liturgy/visible_tefilla.dart';
import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/providers.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/data/tefilla/tefilla.dart';
import 'package:davening/data/tefilla/tefilla_repository.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:davening/ui/compass/amidah_compass_banner.dart';
import 'package:davening/ui/compass/compass_screen.dart';
import 'package:davening/ui/components/book_glyph.dart';
import 'package:davening/ui/navigation.dart';
import 'package:davening/ui/preferences/preferences_screen.dart';
import 'package:davening/ui/tefilla/tefilla_screen.dart';
import 'package:davening/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/disk_asset_bundle.dart';
import 'ui_test_harness.dart';

class _FakeCompassSource implements CompassSensorSource {
  _FakeCompassSource(this._stream);

  final Stream<CompassState> _stream;

  @override
  Stream<CompassState> watch({double? latitude, double? longitude}) => _stream;
}

Future<void> _pumpCompassApp(
  WidgetTester tester,
  PreferencesRepository preferences, {
  CompassSensorSource? compassSource,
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
        clockProvider.overrideWithValue(() => now),
        tefillaScreenBuilderProvider.overrideWithValue(fakeTefillaScreen),
        if (compassSource != null) compassSourceProvider.overrideWithValue(compassSource),
      ],
      child: DaveningApp(navigatorObservers: [?observer]),
    ),
  );
  await settleApp(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drawer shows Kotel compass directly below Zmanim and opens CompassScreen', (tester) async {
    final observer = RouteStackObserver();
    final prefs = await preferencesWith({'onboarding_done': true, 'manual_city': 'JOHANNESBURG'});
    await _pumpCompassApp(
      tester,
      prefs,
      compassSource: _FakeCompassSource(Stream.value(const CompassUnavailable())),
      observer: observer,
    );

    await openDrawer(tester);
    final drawer = find.byType(Drawer);
    final zmanimItem = find.descendant(of: drawer, matching: find.text('Zmanim'));
    final compassItem = find.byKey(const ValueKey('drawer-compass'));
    final settingsItem = find.descendant(of: drawer, matching: find.text('Settings'));

    expect(compassItem, findsOneWidget);
    expect(tester.getRect(zmanimItem).bottom, lessThanOrEqualTo(tester.getRect(compassItem).top));
    expect(tester.getRect(compassItem).bottom, lessThanOrEqualTo(tester.getRect(settingsItem).top));

    await tester.tap(compassItem);
    await settleApp(tester);

    expect(find.byType(CompassScreen), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.compass]);

    await openDrawer(tester);
    final selectedMaterial = tester.widget<Material>(
      find.descendant(of: find.byKey(const ValueKey('drawer-compass')), matching: find.byType(Material)).first,
    );
    expect(selectedMaterial.color, isNot(Colors.transparent));
  });

  testWidgets('CompassScreen without location shows location request and Settings button', (tester) async {
    final device = NoDeviceLocation();
    final prefs = await preferencesWith({'onboarding_done': true});
    await _pumpCompassApp(
      tester,
      prefs,
      compassSource: _FakeCompassSource(Stream.value(const CompassUnavailable())),
      device: device,
    );

    await tapDrawerItem(tester, find.byKey(const ValueKey('drawer-compass')));
    expect(find.byType(CompassScreen), findsOneWidget);
    expect(find.text('Use device location'), findsOneWidget);
    expect(find.text('Choose city in Settings'), findsOneWidget);

    await tester.tap(find.text('Use device location'));
    await settleApp(tester);
    expect(device.permissionRequests, 1);

    await tester.tap(find.text('Choose city in Settings'));
    await settleApp(tester);
    expect(find.byType(PreferencesScreen), findsOneWidget);
  });

  testWidgets('CompassScreen with Johannesburg and CompassUnavailable shows 7° N, distance, and fallback note',
      (tester) async {
    final prefs = await preferencesWith({'onboarding_done': true, 'manual_city': 'JOHANNESBURG'});
    await _pumpCompassApp(
      tester,
      prefs,
      compassSource: _FakeCompassSource(Stream.value(const CompassUnavailable())),
    );

    await tapDrawerItem(tester, find.byKey(const ValueKey('drawer-compass')));
    expect(find.text('Johannesburg'), findsOneWidget);
    expect(find.text('Face 7° N'), findsOneWidget);
    expect(find.text('Compass sensor unavailable. Showing fixed bearing from North.'), findsOneWidget);
    expect(find.text('7° N'), findsOneWidget);
    expect(find.text('6,492 km to Kotel'), findsOneWidget);
  });

  testWidgets('CompassScreen updates live with CompassActive and calibration warning', (tester) async {
    final controller = StreamController<CompassState>();
    addTearDown(controller.close);
    final prefs = await preferencesWith({'onboarding_done': true, 'manual_city': 'NEW_YORK'});
    await _pumpCompassApp(
      tester,
      prefs,
      compassSource: _FakeCompassSource(controller.stream),
    );

    await tapDrawerItem(tester, find.byKey(const ValueKey('drawer-compass')));
    expect(find.text('Face 54° NE'), findsOneWidget);
    expect(find.text('Waiting for compass sensor…'), findsOneWidget);

    controller.add(const CompassActive(CompassReading(heading: 10.0, isTrueNorth: true)));
    await tester.pumpAndSettle();
    expect(find.text('Turn right 44°'), findsOneWidget);
    expect(find.text('True north'), findsOneWidget);
    expect(find.text('Move your phone in a figure-8 to calibrate the compass.'), findsNothing);

    controller.add(
      const CompassActive(
        CompassReading(heading: 53.0, isTrueNorth: false, needsCalibration: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Facing the Kotel'), findsOneWidget);
    expect(find.text('Magnetic north'), findsOneWidget);
    expect(find.text('Move your phone in a figure-8 to calibrate the compass.'), findsOneWidget);

    controller.add(const CompassActive(CompassReading(heading: 100.0, isTrueNorth: true)));
    await tester.pumpAndSettle();
    expect(find.text('Turn left 46°'), findsOneWidget);
    expect(find.text('Move your phone in a figure-8 to calibrate the compass.'), findsNothing);
    expect(find.text('Rhumb line'), findsNothing);
  });

  testWidgets('TefillaScreen renders AmidahCompassBanner and pushes CompassScreen with back button',
      (tester) async {
    final prefs = await preferencesWith({'onboarding_done': true, 'manual_city': 'JOHANNESBURG'});
    const mincha = Tefilla(
      type: TefillaType.mincha,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(
          title: 'אשרי',
          paragraphs: [TefillaParagraph(he: 'אשרי יושבי ביתך')],
        ),
        TefillaSection(
          title: 'עמידה',
          compass: true,
          paragraphs: [TefillaParagraph(he: 'אדני שפתי תפתח')],
        ),
      ],
    );
    final visible = buildVisibleTefilla(mincha, null);
    final observer = RouteStackObserver();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesRepositoryProvider.overrideWithValue(prefs),
          visibleTefillaProvider(TefillaType.mincha).overrideWith((ref) async => visible),
          compassSourceProvider.overrideWithValue(_FakeCompassSource(Stream.value(const CompassUnavailable()))),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          navigatorObservers: [observer],
          home: const TefillaScreen(type: TefillaType.mincha),
        ),
      ),
    );
    await settleApp(tester);

    final banner = find.byKey(const ValueKey('amidah-compass-banner'));
    expect(banner, findsOneWidget);
    expect(find.byType(AmidahCompassBanner), findsOneWidget);
    expect(find.text('Face 7° N toward the Kotel'), findsOneWidget);

    await tester.tap(banner);
    await settleApp(tester);

    expect(find.byType(CompassScreen), findsOneWidget);
    final screen = tester.widget<CompassScreen>(find.byType(CompassScreen));
    expect(screen.showBackButton, isTrue);
    expect(find.byType(DrawerMenuButton), findsNothing);
    expect(find.byType(BackButton), findsOneWidget);
    expect(observer.names.last, Destinations.compass);

    await tester.tap(find.byType(BackButton));
    await settleApp(tester);

    expect(find.byType(CompassScreen), findsNothing);
    expect(find.byType(TefillaScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('amidah-compass-banner')), findsOneWidget);
  });

  testWidgets('TefillaScreen hides AmidahCompassBanner when showAmidahCompass is off', (tester) async {
    final prefs = await preferencesWith({
      'onboarding_done': true,
      'manual_city': 'JOHANNESBURG',
      'show_amidah_compass': false,
    });
    const mincha = Tefilla(
      type: TefillaType.mincha,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(
          title: 'עמידה',
          compass: true,
          paragraphs: [TefillaParagraph(he: 'אדני שפתי תפתח')],
        ),
      ],
    );
    final visible = buildVisibleTefilla(mincha, null);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesRepositoryProvider.overrideWithValue(prefs),
          visibleTefillaProvider(TefillaType.mincha).overrideWith((ref) async => visible),
          compassSourceProvider.overrideWithValue(_FakeCompassSource(Stream.value(const CompassUnavailable()))),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const TefillaScreen(type: TefillaType.mincha),
        ),
      ),
    );
    await settleApp(tester);

    expect(find.byKey(const ValueKey('amidah-compass-banner')), findsNothing);
    expect(find.byType(AmidahCompassBanner), findsNothing);
  });
}
