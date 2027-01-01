import 'package:davening/app.dart';
import 'package:davening/data/analytics/telemetry_service.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/location_repository.dart';
import 'package:davening/data/preferences/preference_enums.dart';
import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/providers.dart';
import 'package:davening/data/tefilla/tefilla_repository.dart';
import 'package:davening/ui/compass/compass_screen.dart';
import 'package:davening/ui/components/hebrew_text.dart';
import 'package:davening/ui/home/home_screen.dart';
import 'package:davening/ui/navigation.dart';
import 'package:davening/ui/preferences/preferences_screen.dart';
import 'package:davening/ui/zmanim/zmanim_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/disk_asset_bundle.dart';
import 'ui_test_harness.dart';

class _RecordingTelemetryService implements TelemetryService {
  final List<String> screenViews = [];

  @override
  Future<void> setEnabled(bool enabled) async {}

  @override
  Future<void> logScreenView(String name) async {
    screenViews.add(name);
  }

  @override
  Future<void> logEvent(String name, [Map<String, Object>? params]) async {}
}

class _PermittedNoPositionDeviceLocation extends NoDeviceLocation {
  @override
  Future<bool> hasPermission() async => true;
}

Future<void> _pumpConfiguredApp(
  WidgetTester tester,
  PreferencesRepository preferences, {
  DateTime? clock,
  TelemetryService? telemetry,
  DeviceLocationSource? device,
  RouteStackObserver? observer,
  TefillaScreenBuilder? tefillaBuilder,
}) async {
  TimeZones.ensureInitialized();
  final now = clock ?? DateTime.utc(2026, 11, 11, 10);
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
        tefillaScreenBuilderProvider.overrideWithValue(tefillaBuilder ?? fakeTefillaScreen),
        if (telemetry != null) telemetryServiceProvider.overrideWithValue(telemetry),
      ],
      child: DaveningApp(navigatorObservers: [?observer]),
    ),
  );
  await settleApp(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('bottom nav switches destinations above Home and tapping the selected tab is a no-op',
      (tester) async {
    final observer = RouteStackObserver();
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}), observer: observer);
    expect(observer.names, [Destinations.home]);
    expect(find.byType(Drawer), findsNothing);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 0);

    await tapNavTab(tester, 'nav-home');
    expect(observer.names, [Destinations.home]);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tapNavTab(tester, 'nav-zmanim');
    expect(find.byType(ZmanimScreen), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.zmanim]);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);

    await tapNavTab(tester, 'nav-zmanim');
    expect(observer.names, [Destinations.home, Destinations.zmanim]);

    await tapNavTab(tester, 'nav-compass');
    expect(find.byType(CompassScreen), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.compass]);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2);

    await tapNavTab(tester, 'nav-settings');
    expect(find.byType(PreferencesScreen), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.preferences]);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 3);

    await tapNavTab(tester, 'nav-home');
    expect(observer.names, [Destinations.home]);
    expect(find.byKey(const ValueKey('home-SHACHARIT')), findsOneWidget);
    expect(find.text('Shacharit'), findsOneWidget);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 0);
  });

  testWidgets('home buttons open tefillot and back returns to Home', (tester) async {
    final observer = RouteStackObserver();
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}), observer: observer);

    for (final (key, title) in [
      ('home-SHACHARIT', 'Fake Shacharit'),
      ('home-MINCHA', 'Fake Mincha'),
      ('home-MAARIV', 'Fake Maariv'),
      ('home-KIDDUSH_LEVANA', 'Fake Kiddush Levana'),
    ]) {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.tap(find.byKey(ValueKey(key)));
      await settleApp(tester);
      expect(find.text(title), findsOneWidget);
      expect(observer.names, [Destinations.home, Destinations.tefilla]);

      await tester.binding.handlePopRoute();
      await settleApp(tester);
      expect(observer.names, [Destinations.home]);
      expect(find.byType(HomeScreen), findsOneWidget);
    }
  });

  testWidgets("home shows Other prayers without duplicating Today's occasions and uses chosen Hebrew font",
      (tester) async {
    await _pumpConfiguredApp(
      tester,
      await preferencesWith({'onboarding_done': true, 'hebrew_font': 'TAAMEY_D'}),
      clock: DateTime.utc(2026, 11, 11, 10),
    );

    expect(find.text("Today's occasions"), findsNothing);
    expect(find.text('Other prayers'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-KIDDUSH_LEVANA')), findsOneWidget);

    final shacharitButton = find.byKey(const ValueKey('home-SHACHARIT'));
    final hebrewWidget = find.descendant(of: shacharitButton, matching: find.byType(HebrewText));
    expect(hebrewWidget, findsOneWidget);
    final textWidget = tester.widget<Text>(find.descendant(of: hebrewWidget, matching: find.byType(Text)));
    expect(textWidget.style?.fontFamily, 'TaameyD');

    await _pumpConfiguredApp(
      tester,
      await preferencesWith({'onboarding_done': true}),
      clock: DateTime.utc(2026, 11, 16, 10),
    );

    expect(find.text("Today's occasions"), findsOneWidget);
    expect(find.text('Other prayers'), findsNothing);
    expect(find.byKey(const ValueKey('home-KIDDUSH_LEVANA')), findsOneWidget);
  });

  testWidgets('navigation logs screen views through telemetry', (tester) async {
    final telemetry = _RecordingTelemetryService();
    await _pumpConfiguredApp(
      tester,
      await preferencesWith({'onboarding_done': true}),
      telemetry: telemetry,
    );

    await tester.tap(find.byKey(const ValueKey('home-SHACHARIT')));
    await settleApp(tester);
    await tester.binding.handlePopRoute();
    await settleApp(tester);
    await tapNavTab(tester, 'nav-zmanim');
    await tapNavTab(tester, 'nav-compass');
    await tapNavTab(tester, 'nav-settings');
    await tapNavTab(tester, 'nav-home');

    expect(telemetry.screenViews, ['tefilla_shacharit', 'zmanim', 'compass', 'preferences', 'home']);
  });

  testWidgets('home highlights current prayer without Suggested pill, shows quick zmanim, and supports customization',
      (tester) async {
    final prefs = await preferencesWith({
      'onboarding_done': true,
      'manual_city': 'JERUSALEM',
      'time_format': '24H',
    });
    await _pumpConfiguredApp(
      tester,
      prefs,
      clock: DateTime.utc(2026, 12, 6, 8, 0),
    );

    expect(find.text('Suggested'), findsNothing);
    expect(find.text('Chanukah'), findsOneWidget);
    expect(find.text('Full Hallel'), findsOneWidget);
    expect(find.text("Today's occasions"), findsOneWidget);
    expect(find.byKey(const ValueKey('home-CHANUKKA')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-zman-SUNRISE')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-zman-SHEMA_GRA')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-zman-TEFILLA_GRA')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-zman-CHATZOS')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-zman-SUNSET')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-zman-TZEIS')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-zman-SHEMA_MGA')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-zmanim-customize')));
    await settleApp(tester);
    await tester.tap(find.byKey(const ValueKey('home-zman-option-SHEMA_MGA')));
    await settleApp(tester);
    await tester.tap(find.text('Done'));
    await settleApp(tester);
    expect(find.byKey(const ValueKey('home-zman-SHEMA_MGA')), findsOneWidget);

    await prefs.setShowHomeZmanim(false);
    await settleApp(tester);
    expect(find.byKey(const ValueKey('home-zmanim-card')), findsNothing);

    await prefs.setShowHomeZmanim(true);
    await settleApp(tester);
    await tester.tap(find.byKey(const ValueKey('home-zmanim-card')));
    await settleApp(tester);
    expect(find.byType(ZmanimScreen), findsOneWidget);
  });

  testWidgets('home shows Set location card when location is missing and opens Zmanim', (tester) async {
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}));

    expect(find.text('Zmanim · Set location'), findsOneWidget);
    expect(find.text('Rosh Chodesh'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-zmanim-card')));
    await settleApp(tester);
    expect(find.byType(ZmanimScreen), findsOneWidget);
  });

  testWidgets('home fits in landscape without overflow', (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpConfiguredApp(
      tester,
      await preferencesWith({'onboarding_done': true, 'manual_city': 'JERUSALEM'}),
      clock: DateTime.utc(2026, 12, 6, 8, 0),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('zmanim supports day navigation and Today reset chip', (tester) async {
    await _pumpConfiguredApp(
      tester,
      await preferencesWith({'onboarding_done': true, 'manual_city': 'JERUSALEM', 'time_format': '24H'}),
      clock: DateTime.utc(2026, 11, 11, 8, 0),
    );

    await tapNavTab(tester, 'nav-zmanim');
    expect(find.text('Wednesday, 11 November 2026'), findsOneWidget);
    expect(find.text('Today'), findsNothing);

    await tester.tap(find.byTooltip('Next day'));
    await settleApp(tester);
    expect(find.text('Thursday, 12 November 2026'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous day'));
    await settleApp(tester);
    expect(find.text('Wednesday, 11 November 2026'), findsOneWidget);
    expect(find.text('Today'), findsNothing);

    await tester.tap(find.byTooltip('Previous day'));
    await settleApp(tester);
    expect(find.text('Tuesday, 10 November 2026'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await settleApp(tester);
    expect(find.text('Wednesday, 11 November 2026'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
  });

  testWidgets('zmanim formats times according to 12h and 24h preferences', (tester) async {
    final prefs = await preferencesWith({
      'onboarding_done': true,
      'manual_city': 'JERUSALEM',
      'time_format': '12H',
    });
    await _pumpConfiguredApp(tester, prefs, clock: DateTime.utc(2026, 11, 11, 8, 0));

    await tapNavTab(tester, 'nav-zmanim');
    expect(find.textContaining('AM'), findsWidgets);
    expect(find.textContaining('PM'), findsWidgets);

    await prefs.setTimeFormat(TimeFormatMode.hour24);
    await settleApp(tester);
    expect(find.textContaining('AM'), findsNothing);
    expect(find.textContaining('PM'), findsNothing);
  });

  testWidgets('zmanim no-location card provides working Choose a city button and Retry location when permitted',
      (tester) async {
    await _pumpConfiguredApp(
      tester,
      await preferencesWith({'onboarding_done': true}),
      device: _PermittedNoPositionDeviceLocation(),
    );

    await tapNavTab(tester, 'nav-zmanim');
    expect(find.text('Retry location'), findsOneWidget);
    expect(find.text('Use my location'), findsNothing);

    await tester.tap(find.text('Choose a city'));
    await settleApp(tester);
    expect(find.byType(PreferencesScreen), findsOneWidget);
  });

  testWidgets('cold start restores recent active tefilla and clears when returning home or expired', (tester) async {
    final start = DateTime.utc(2026, 12, 30, 8, 0);
    final prefs = await preferencesWith({
      'onboarding_done': true,
      'last_seen_changelog_version': 999,
      'manual_city': 'JERUSALEM',
    });
    await _pumpConfiguredApp(tester, prefs, clock: start, tefillaBuilder: buildTefillaScreen);

    await tester.tap(find.byKey(const ValueKey('home-MINCHA')));
    await settleApp(tester);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Mincha')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    await _pumpConfiguredApp(
      tester,
      await PreferencesRepository.load(),
      clock: start.add(const Duration(minutes: 20)),
      tefillaBuilder: buildTefillaScreen,
    );
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Mincha')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settleApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    await _pumpConfiguredApp(
      tester,
      await PreferencesRepository.load(),
      clock: start.add(const Duration(minutes: 25)),
      tefillaBuilder: buildTefillaScreen,
    );
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Mincha')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-SHACHARIT')));
    await settleApp(tester);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Shacharit')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    await _pumpConfiguredApp(
      tester,
      await PreferencesRepository.load(),
      clock: start.add(const Duration(hours: 3)),
      tefillaBuilder: buildTefillaScreen,
    );
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Shacharit')), findsNothing);
  });
}
