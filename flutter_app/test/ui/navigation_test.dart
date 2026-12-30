import 'package:davening/app.dart';
import 'package:davening/data/analytics/telemetry_service.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/location_repository.dart';
import 'package:davening/data/preferences/preference_enums.dart';
import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/providers.dart';
import 'package:davening/data/tefilla/tefilla_repository.dart';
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
        clockProvider.overrideWithValue(() => now),
        tefillaScreenBuilderProvider.overrideWithValue(fakeTefillaScreen),
        if (telemetry != null) telemetryServiceProvider.overrideWithValue(telemetry),
      ],
      child: DaveningApp(navigatorObservers: [?observer]),
    ),
  );
  await settleApp(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drawer destinations replace whatever is above Home', (tester) async {
    final observer = RouteStackObserver();
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}), observer: observer);
    expect(observer.names, [Destinations.home]);

    await tapDrawerItem(tester, find.text('Shacharit'));
    expect(find.text('Fake Shacharit'), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tapDrawerItem(tester, find.text('Mincha'));
    expect(find.text('Fake Mincha'), findsOneWidget);
    expect(find.text('Fake Shacharit'), findsNothing);
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tapDrawerItem(tester, find.text('Kiddush Levana'));
    expect(find.text('Fake Kiddush Levana'), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tapDrawerItem(tester, find.text('Zmanim'));
    expect(find.byType(ZmanimScreen), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.zmanim]);

    await tapDrawerItem(tester, find.text('Settings'));
    expect(find.byType(PreferencesScreen), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.preferences]);

    await tapDrawerItem(tester, find.text('Shacharit'));
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tapDrawerItem(tester, find.text('Home'));
    expect(observer.names, [Destinations.home]);
    expect(find.byKey(const ValueKey('home-SHACHARIT')), findsOneWidget);
    expect(find.text('Shacharit'), findsOneWidget);
  });

  testWidgets('choosing the open destination again only closes the drawer', (tester) async {
    final observer = RouteStackObserver();
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}), observer: observer);

    await tapDrawerItem(tester, find.text('Mincha'));
    await tapDrawerItem(tester, find.text('Mincha'));
    expect(observer.names, [Destinations.home, Destinations.tefilla]);
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('home buttons open tefillot and back returns to Home', (tester) async {
    final observer = RouteStackObserver();
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}), observer: observer);

    await tester.tap(find.byKey(const ValueKey('home-MAARIV')));
    await settleApp(tester);
    expect(find.text('Fake Maariv'), findsOneWidget);
    expect(observer.names, [Destinations.home, Destinations.tefilla]);

    await tester.binding.handlePopRoute();
    await settleApp(tester);
    expect(observer.names, [Destinations.home]);
  });

  testWidgets('the drawer marks the current destination as selected', (tester) async {
    await pumpApp(tester, await preferencesWith({'onboarding_done': true}));
    await tapDrawerItem(tester, find.text('Zmanim'));
    await openDrawer(tester);
    final zmanim = tester.widget<Material>(
      find.ancestor(of: find.text('Zmanim').last, matching: find.byType(Material)).first,
    );
    final home = tester.widget<Material>(
      find.ancestor(of: find.text('Home'), matching: find.byType(Material)).first,
    );
    expect(zmanim.color, isNot(Colors.transparent));
    expect(home.color, Colors.transparent);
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
    await tapDrawerItem(tester, find.text('Zmanim'));
    await tapDrawerItem(tester, find.text('Settings'));
    await tapDrawerItem(tester, find.text('Home'));

    expect(telemetry.screenViews, ['tefilla_shacharit', 'zmanim', 'preferences', 'home']);
  });

  testWidgets('drawer tefilla Hebrew labels use the chosen Hebrew font', (tester) async {
    await pumpApp(tester, await preferencesWith({'onboarding_done': true, 'hebrew_font': 'TAAMEY_D'}));
    await openDrawer(tester);

    final shacharitDrawerItem = find.byKey(const ValueKey('drawer-SHACHARIT'));
    final hebrewWidget = find.descendant(of: shacharitDrawerItem, matching: find.byType(HebrewText));
    expect(hebrewWidget, findsOneWidget);
    final textWidget = tester.widget<Text>(find.descendant(of: hebrewWidget, matching: find.byType(Text)));
    expect(textWidget.style?.fontFamily, 'TaameyD');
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

    await tapDrawerItem(tester, find.text('Zmanim'));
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

    await tapDrawerItem(tester, find.text('Zmanim'));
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

    await tapDrawerItem(tester, find.text('Zmanim'));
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
    await _pumpConfiguredApp(tester, prefs, clock: start);

    await tester.tap(find.byKey(const ValueKey('home-MINCHA')));
    await settleApp(tester);
    expect(find.text('Fake Mincha'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    await _pumpConfiguredApp(
      tester,
      await PreferencesRepository.load(),
      clock: start.add(const Duration(minutes: 20)),
    );
    expect(find.text('Fake Mincha'), findsOneWidget);

    await tapDrawerItem(tester, find.text('Home'));
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    await _pumpConfiguredApp(
      tester,
      await PreferencesRepository.load(),
      clock: start.add(const Duration(minutes: 25)),
    );
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Fake Mincha'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('home-SHACHARIT')));
    await settleApp(tester);
    expect(find.text('Fake Shacharit'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    await _pumpConfiguredApp(
      tester,
      await PreferencesRepository.load(),
      clock: start.add(const Duration(hours: 3)),
    );
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Fake Shacharit'), findsNothing);
  });
}
