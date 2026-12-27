import 'package:davening/data/calendar/city_preset.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/davening_location.dart';
import 'package:davening/data/calendar/zmanim_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> labels(List<ZmanEntry> entries) => [for (final entry in entries) entry.formattedTime];

void main() {
  test('Los Angeles zmanim are computed and formatted in Pacific time, matching KosherJava', () {
    final location = CityPreset.losAngeles.toLocation();
    final entries = ZmanimCalculator.entriesFor(location, const CivilDate(2026, 7, 12));
    expect(labels(entries), [
      '04:21',
      '04:50',
      '05:49',
      '08:48',
      '09:24',
      '10:12',
      '10:36',
      '12:58',
      '13:34',
      '17:07',
      '18:37',
      '20:07',
      '20:49',
      '21:18',
    ]);
  });

  test('Melbourne zmanim during Australian daylight time match KosherJava', () {
    final location = CityPreset.melbourne.toLocation();
    final entries = ZmanimCalculator.entriesFor(location, const CivilDate(2026, 12, 21));
    expect(labels(entries), [
      '04:13',
      '04:47',
      '05:53',
      '09:00',
      '09:36',
      '10:26',
      '10:50',
      '13:17',
      '13:55',
      '17:36',
      '19:09',
      '20:42',
      '21:29',
      '21:53',
    ]);
  });

  test('table takes the civil date in the location zone, not the device zone', () {
    final location = CityPreset.losAngeles.toLocation();
    final lateEveningInLosAngeles = instantAt(const CivilDate(2026, 7, 12), location.timeZone, 23, 30);
    final table = ZmanimCalculator.tableFor(location, lateEveningInLosAngeles);
    expect(table.date, const CivilDate(2026, 7, 12));
    expect(table.civilDate, 'Sunday, 12 July 2026');
    expect(table.entries.map((entry) => entry.zman), Zman.values);
    expect(table.entries.first.hebrewName, 'עלות השחר');
  });

  test('zmanim that never occur render as an em dash', () {
    final entries = ZmanimCalculator.entriesFor(CityPreset.london.toLocation(), const CivilDate(2026, 6, 21));
    final alos = entries.firstWhere((entry) => entry.zman == Zman.alos);
    expect(alos.time, isNull);
    expect(alos.formattedTime, ZmanimCalculator.missingTime);
  });

  test('below sea level presets compute at sea level instead of failing', () {
    final tiberias = CityPreset.tiberias.toLocation();
    final atSeaLevel = DaveningLocation(
      description: 'Tiberias at sea level',
      latitude: tiberias.latitude,
      longitude: tiberias.longitude,
      elevationMeters: 0,
      timeZone: tiberias.timeZone,
      inIsrael: true,
    );
    const date = CivilDate(2026, 7, 12);
    expect(
      labels(ZmanimCalculator.entriesFor(tiberias, date)),
      labels(ZmanimCalculator.entriesFor(atSeaLevel, date)),
    );
  });

  test('all 51 city presets resolve their time zones', () {
    expect(CityPreset.values, hasLength(51));
    for (final city in CityPreset.values) {
      final location = city.toLocation();
      expect(location.timeZone!.name, city.timeZoneId);
      expect(CityPreset.fromId(city.id), city);
    }
  });

  test('12-hour formatTime formats AM, noon PM, evening PM and midnight AM', () {
    final ny = TimeZones.location('America/New_York');
    const date = CivilDate(2026, 7, 12);
    expect(ZmanimCalculator.formatTime(instantAt(date, ny, 0, 5), ny, use24Hour: false), '12:05 AM');
    expect(ZmanimCalculator.formatTime(instantAt(date, ny, 6, 42), ny, use24Hour: false), '6:42 AM');
    expect(ZmanimCalculator.formatTime(instantAt(date, ny, 12, 15), ny, use24Hour: false), '12:15 PM');
    expect(ZmanimCalculator.formatTime(instantAt(date, ny, 19, 8), ny, use24Hour: false), '7:08 PM');
    expect(ZmanimCalculator.formatTime(null, ny, use24Hour: false), ZmanimCalculator.missingTime);
  });

  test('tableForDate and nextZmanIndex support date selection and highlighting', () {
    final location = CityPreset.losAngeles.toLocation();
    const date = CivilDate(2026, 7, 12);
    final table = ZmanimCalculator.tableForDate(location, date, use24Hour: false);
    expect(table.date, date);
    expect(table.entries.first.formattedTime, '4:21 AM');

    final beforeAll = instantAt(date, location.timeZone, 3, 0);
    expect(ZmanimCalculator.nextZmanIndex(table, beforeAll), 0);

    final afterChatzos = instantAt(date, location.timeZone, 13, 0);
    expect(ZmanimCalculator.nextZmanIndex(table, afterChatzos), Zman.minchaGedola.index);

    final afterAll = instantAt(date, location.timeZone, 22, 0);
    expect(ZmanimCalculator.nextZmanIndex(table, afterAll), isNull);
  });
}
