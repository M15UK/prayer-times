import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/timetable.dart';

import '../unit/data/calculated_timetable_test.dart' show minutesOf;
import '../unit/data/real_places.dart';

// Not in test/unit: the daily job must pass everything there before it
// publishes London's times, and the yearly job adds years these haven't seen.

/// Every official Saudi timetable the app is built with.
Iterable<(Place, int, Timetable)> officialTimetables() sync* {
  for (final city in realPlaces()) {
    if (!city.timetablePath.startsWith('saudi/')) continue;
    for (final file in Directory('api/v1/${city.timetablePath}').listSync()) {
      final year = int.parse(file.uri.pathSegments.last.split('.').first);
      final json = jsonDecode(File(file.path).readAsStringSync());
      yield (city, year, Timetable.fromJson(json));
    }
  }
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('every Saudi city is built into the app, for no internet', () {
    final pubspec = File('pubspec.yaml').readAsLinesSync();

    for (final city in realPlaces()) {
      if (!city.timetablePath.startsWith('saudi/')) continue;
      expect(pubspec, contains('    - api/v1/${city.timetablePath}/'));
    }
  });

  test('calculated Saudi times are the official ones, but for a second here '
      'and there that turns the minute', () {
    var compared = 0;
    var different = 0;
    var furthest = 0;
    for (final (city, year, official) in officialTimetables()) {
      final ours = calculateTimetable(
        latitude: city.latitude,
        longitude: city.longitude,
        timeZone: city.timeZone,
        year: year,
        method: CalculatedMethod.ummAlQura,
      );
      for (final MapEntry(key: date, value: day) in official.days.entries) {
        for (final prayer in Prayer.values) {
          final gap =
              minutesOf(ours.days[date]!.start[prayer]!) -
              minutesOf(day.start[prayer]!);
          compared++;
          if (gap != 0) different++;
          if (gap.abs() > furthest) furthest = gap.abs();
        }
      }
    }

    printOnFailure('$different of $compared differ, by up to $furthest');
    expect(compared, greaterThan(700000));
    expect(different / compared, lessThan(0.01));
    expect(furthest, lessThanOrEqualTo(1));
  });
}
