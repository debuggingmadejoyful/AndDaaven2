import 'dart:convert';
import 'dart:io';

import 'package:davening/data/calendar/city_preset.dart';
import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/israel_mode.dart';
import 'package:davening/data/calendar/jewish_date_provider.dart';
import 'package:davening/data/calendar/zmanim_calculator.dart';
import 'package:davening/data/liturgy/liturgy_engine.dart';
import 'package:davening/data/tefilla/tefilla_condition.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:flutter_test/flutter_test.dart';

CivilDate parseDate(String value) {
  final parts = value.split('-').map(int.parse).toList();
  return CivilDate(parts[0], parts[1], parts[2]);
}

List<String> readGzippedLines(String path) => utf8
    .decode(gzip.decode(File(path).readAsBytesSync()))
    .split('\n')
    .where((line) => line.isNotEmpty)
    .toList();

String bits(Iterable<bool> values) => values.map((value) => value ? '1' : '0').join();

void main() {
  final liturgyLines = readGzippedLines('test/fixtures/kosherjava_liturgy.txt.gz');
  final longRangeLines = readGzippedLines('test/fixtures/kosherjava_liturgy_2000_2060.txt.gz');
  final zmanimLines = File('test/fixtures/kosherjava_zmanim.txt')
      .readAsLinesSync()
      .where((line) => line.isNotEmpty)
      .toList();

  test('liturgy rulings match KosherJava day by day for four years', () {
    final mismatches = <String>[];
    for (final line in liturgyLines) {
      final fields = line.split('|');
      final date = parseDate(fields[0]);
      final inIsrael = fields[1] == '1';
      const settings = LiturgySettings();
      final shacharit = LiturgyEngine.evaluate(TefillaType.shacharit, date, inIsrael, settings)!;
      final mincha = LiturgyEngine.evaluate(TefillaType.mincha, date, inIsrael, settings)!;
      final maariv = LiturgyEngine.evaluate(TefillaType.maariv, date, inIsrael, settings)!;
      final actual = [
        bits(TefillaCondition.values.map(shacharit.isSaid)),
        bits([mincha.isSaid(TefillaCondition.tachanun)]),
        bits([maariv.isSaid(TefillaCondition.tachanun)]),
        bits(TefillaCondition.values.map(shacharit.recentlySwitched.contains)),
        shacharit.omerCount?.toString() ?? '',
        shacharit.omerCountHebrew ?? '',
      ];
      final expected = fields.sublist(2, 8);
      for (var i = 0; i < expected.length; i++) {
        if (expected[i] != actual[i]) {
          mismatches.add('${fields[0]} israel=$inIsrael field=$i expected=${expected[i]} actual=${actual[i]}');
        }
      }
    }
    expect(mismatches, isEmpty, reason: mismatches.take(40).join('\n'));
  });

  test('rulings, Hebrew dates and parshiyot match KosherJava for 2000 to 2060', () {
    final utc = TimeZones.location('Etc/UTC');
    final mismatches = <String>[];
    for (final line in longRangeLines) {
      final fields = line.split('|');
      final date = parseDate(fields[0]);
      final inIsrael = fields[1] == '1';
      const settings = LiturgySettings();
      final shacharit = LiturgyEngine.evaluate(TefillaType.shacharit, date, inIsrael, settings)!;
      final mincha = LiturgyEngine.evaluate(TefillaType.mincha, date, inIsrael, settings)!;
      final day = JewishDateProvider.liturgicalDay(
        instantAt(date, utc, 12),
        null,
        inIsrael ? IsraelMode.israel : IsraelMode.diaspora,
        utc,
      );
      final actual = [
        bits(TefillaCondition.values.map(shacharit.isSaid)),
        bits([mincha.isSaid(TefillaCondition.tachanun)]),
        bits(TefillaCondition.values.map(shacharit.recentlySwitched.contains)),
        shacharit.omerCount?.toString() ?? '',
        day.hebrewDate,
        day.englishDate,
        day.parsha,
      ];
      final expected = fields.sublist(2);
      for (var i = 0; i < expected.length; i++) {
        if (expected[i] != actual[i]) {
          mismatches.add('${fields[0]} israel=$inIsrael field=$i expected=${expected[i]} actual=${actual[i]}');
        }
      }
    }
    expect(longRangeLines.length, greaterThan(44000));
    expect(mismatches, isEmpty, reason: '${mismatches.length}\n${mismatches.take(60).join('\n')}');
  });

  test('liturgical day strings and sunset rollover match KosherJava', () {
    final jerusalem = CityPreset.jerusalem.toLocation();
    final newYork = CityPreset.newYork.toLocation();
    final mismatches = <String>[];
    var maxRolloverDrift = Duration.zero;
    for (final line in liturgyLines) {
      final fields = line.split('|');
      final date = parseDate(fields[0]);
      final inIsrael = fields[1] == '1';
      final location = inIsrael ? jerusalem : newYork;
      final noon = instantAt(date, location.timeZone, 12);
      final day = JewishDateProvider.liturgicalDay(noon, location, IsraelMode.auto, location.timeZone);
      final actual = [day.hebrewDate, day.englishDate, day.parsha];
      final expected = fields.sublist(8, 11);
      for (var i = 0; i < expected.length; i++) {
        if (expected[i] != actual[i]) {
          mismatches.add('${fields[0]} israel=$inIsrael field=${8 + i} expected=${expected[i]} actual=${actual[i]}');
        }
      }
      final expectedRollover = DateTime.fromMillisecondsSinceEpoch(int.parse(fields[11]), isUtc: true);
      final drift = day.nextRolloverAt.difference(expectedRollover).abs();
      if (drift > maxRolloverDrift) maxRolloverDrift = drift;
    }
    expect(mismatches, isEmpty, reason: mismatches.take(40).join('\n'));
    expect(maxRolloverDrift, lessThan(const Duration(seconds: 1)));
  });

  test('zmanim match KosherJava in each city own time zone', () {
    final mismatches = <String>[];
    var maxDrift = Duration.zero;
    for (final line in zmanimLines) {
      final fields = line.split('|');
      final city = CityPreset.values.firstWhere((value) => value.id == fields[0]);
      final location = city.toLocation();
      final date = parseDate(fields[1]);
      final entries = ZmanimCalculator.entriesFor(location, date);
      for (var i = 0; i < entries.length; i++) {
        final expectedRaw = fields[2 + i];
        final actual = entries[i].time;
        if (expectedRaw.isEmpty || actual == null) {
          if (expectedRaw.isNotEmpty || actual != null) {
            mismatches.add('${fields[0]} ${fields[1]} ${entries[i].zman.name} expected=$expectedRaw actual=$actual');
          }
          continue;
        }
        final expected = DateTime.fromMillisecondsSinceEpoch(int.parse(expectedRaw), isUtc: true);
        final drift = actual.difference(expected).abs();
        if (drift > maxDrift) maxDrift = drift;
        final expectedLabel = ZmanimCalculator.formatTime(expected, location.timeZone);
        if (drift > const Duration(seconds: 1) || entries[i].formattedTime != expectedLabel) {
          mismatches.add(
            '${fields[0]} ${fields[1]} ${entries[i].zman.name} expected=$expected ($expectedLabel) actual=$actual (${entries[i].formattedTime})',
          );
        }
      }
    }
    expect(mismatches, isEmpty, reason: '${mismatches.length} mismatches, max drift $maxDrift\n${mismatches.take(40).join('\n')}');
  });
}
