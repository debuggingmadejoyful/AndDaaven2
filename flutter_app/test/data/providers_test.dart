import 'package:davening/data/calendar/city_preset.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/hebrew_calendar.dart';
import 'package:davening/data/calendar/kosher_support.dart';
import 'package:davening/data/calendar/location_repository.dart';
import 'package:davening/data/preferences/preference_enums.dart';
import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/providers.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/data/tefilla/tefilla_condition.dart';
import 'package:davening/data/tefilla/tefilla_repository.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/disk_asset_bundle.dart';

class FakeDeviceLocationSource implements DeviceLocationSource {
  FakeDeviceLocationSource({this.granted = false, this.coordinates});

  bool granted;
  DeviceCoordinates? coordinates;
  int permissionRequests = 0;

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return granted;
  }

  @override
  Future<DeviceCoordinates?> lastKnown() async => coordinates;
}

Future<T> settle<T>(ProviderContainer container, ProviderListenable<Future<T>> provider) {
  final subscription = container.listen(provider, (_, _) {});
  addTearDown(subscription.close);
  return subscription.read();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final roshChodeshIyar = gregorianDateOfHebrew(5786, JewishDate.IYAR, 1);
  final noonInJerusalem = instantAt(roshChodeshIyar, TimeZones.location('Asia/Jerusalem'), 12);

  Future<ProviderContainer> containerWith(
    Map<String, Object> preferences, {
    FakeDeviceLocationSource? device,
    DateTime? clock,
  }) async {
    SharedPreferences.setMockInitialValues(preferences);
    final repository = await PreferencesRepository.load();
    final container = ProviderContainer(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(repository),
        tefillaRepositoryProvider.overrideWithValue(
          TefillaRepository(bundle: DiskAssetBundle('test/fixtures'), basePath: 'texts'),
        ),
        locationRepositoryProvider.overrideWithValue(
          LocationRepository(deviceSource: device ?? FakeDeviceLocationSource()),
        ),
        clockProvider.overrideWithValue(() => clock ?? noonInJerusalem),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('visible tefilla applies the liturgical day of the manual city', () async {
    final container = await containerWith({'manual_city': 'JERUSALEM'});
    final day = await settle(container, liturgicalDayProvider.future);
    expect(day.gregorianDate, roshChodeshIyar);
    expect(day.inIsrael, isTrue);

    final ruling = await settle(container, rulingProvider(TefillaType.shacharit).future);
    expect(ruling!.isSaid(TefillaCondition.yaalehVeyavo), isTrue);
    expect(ruling.isSaid(TefillaCondition.tachanun), isFalse);

    final visible = await settle(container, visibleTefillaProvider(TefillaType.shacharit).future);
    final titles = visible.sections.map((section) => section.title).toList();
    expect(titles, containsAll(['הלל', 'ספירת העומר']));
    expect(titles, isNot(contains('תחנון')));
    final omer = visible.sections.firstWhere((section) => section.title == 'ספירת העומר');
    expect(omer.omerCount, 16);
  });

  test('turning smart insertions off shows everything and drops the ruling', () async {
    final container = await containerWith({'manual_city': 'JERUSALEM'});
    await settle(container, visibleTefillaProvider(TefillaType.shacharit).future);

    await container.read(preferencesProvider.notifier).setSmartInsertions(false);
    expect(container.read(liturgySettingsProvider).enabled, isFalse);
    expect(await settle(container, rulingProvider(TefillaType.shacharit).future), isNull);
    final visible = await settle(container, visibleTefillaProvider(TefillaType.shacharit).future);
    expect(visible.ruling, isNull);
    expect(visible.sections.map((section) => section.title), contains('תחנון'));
  });

  test('the notifier persists the hebrew font and keeps the tefilla loaded', () async {
    final container = await containerWith({});
    final before = await settle(container, tefillaProvider(TefillaType.shacharit).future);
    expect(container.read(preferencesProvider).hebrewFont, HebrewFont.shofar);
    await container.read(preferencesProvider.notifier).setHebrewFont(HebrewFont.keterYg);
    expect(container.read(preferencesProvider).hebrewFont, HebrewFont.keterYg);
    expect((await SharedPreferences.getInstance()).getString('hebrew_font'), 'KETER_YG');
    expect(identical(await settle(container, tefillaProvider(TefillaType.shacharit).future), before), isTrue);
  });

  test('changing nusach reloads the tefilla from that nusach', () async {
    final container = await containerWith({'manual_city': 'JERUSALEM'});
    expect((await settle(container, tefillaProvider(TefillaType.shacharit).future)).nusach, Nusach.ashkenaz);
    await container.read(preferencesProvider.notifier).setNusach(Nusach.sefard);
    expect(container.read(preferencesProvider).nusach, Nusach.sefard);
    final sefard = await settle(container, tefillaProvider(TefillaType.shacharit).future);
    expect(sefard.nusach, Nusach.sefard);
    expect(sefard.sections.single.title, 'הודו');
    expect(await settle(container, availableTefillotProvider.future), [TefillaType.shacharit, TefillaType.kiddushLevana]);
  });

  test('without a manual city or permission there is no location and no zmanim, and no prompt', () async {
    final device = FakeDeviceLocationSource(coordinates: const DeviceCoordinates(31.778, 35.235));
    final container = await containerWith({}, device: device);
    expect(await settle(container, locationProvider.future), isNull);
    final day = await settle(container, liturgicalDayProvider.future);
    expect(day.usesFallbackRollover, isTrue);
    expect(day.inIsrael, isFalse);
    expect(await settle(container, zmanimProvider.future), isNull);
    expect(await settle(container, locationPermissionProvider.future), isFalse);
    expect(device.permissionRequests, 0);
  });

  test('a granted permission uses the last known device location after a refresh', () async {
    final device = FakeDeviceLocationSource(coordinates: const DeviceCoordinates(31.778, 35.235));
    final container = await containerWith({}, device: device);
    expect(await settle(container, locationProvider.future), isNull);

    device.granted = true;
    container.read(locationRefreshProvider.notifier).refresh();
    final location = await settle(container, locationProvider.future);
    expect(location!.description, LocationRepository.deviceLocationDescription);
    expect(location.inIsrael, isTrue);
    expect(location.timeZone, isNull);
    expect(location.elevationMeters, 0);
    expect(await settle(container, locationPermissionProvider.future), isTrue);
    expect(device.permissionRequests, 0);
  });

  test('zmanim follow the manual city', () async {
    final container = await containerWith({'manual_city': CityPreset.jerusalem.id});
    final table = await settle(container, zmanimProvider.future);
    expect(table!.date, roshChodeshIyar);
    expect(table.entries, hasLength(13));
    expect(table.entries.every((entry) => entry.time != null), isTrue);
  });

  test('rulingProvider passes nusach and jerusalem detection to LiturgyEngine', () async {
    final container = await containerWith({'manual_city': CityPreset.jerusalem.id});
    final ashkRuling = await settle(container, rulingProvider(TefillaType.shacharit).future);
    expect(ashkRuling!.isSaid(TefillaCondition.moridHatal), isFalse);

    await container.read(preferencesProvider.notifier).setNusach(Nusach.sefard);
    final sefardRuling = await settle(container, rulingProvider(TefillaType.shacharit).future);
    expect(sefardRuling!.isSaid(TefillaCondition.moridHatal), isTrue);

    final shushan5786 = gregorianDateOfHebrew(5786, JewishDate.ADAR, 15);
    final noonShushan = instantAt(shushan5786, TimeZones.location('Asia/Jerusalem'), 12);
    final jerusalemContainer = await containerWith({'manual_city': CityPreset.jerusalem.id}, clock: noonShushan);
    final jerusalemRuling = await settle(jerusalemContainer, rulingProvider(TefillaType.shacharit).future);
    expect(jerusalemRuling!.isSaid(TefillaCondition.alHanissimPurim), isTrue);

    final telAvivContainer = await containerWith({'manual_city': CityPreset.telAviv.id}, clock: noonShushan);
    final telAvivRuling = await settle(telAvivContainer, rulingProvider(TefillaType.shacharit).future);
    expect(telAvivRuling!.isSaid(TefillaCondition.alHanissimPurim), isFalse);
  });
}
