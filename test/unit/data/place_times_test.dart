import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/adjusted_timetable.dart';
import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/calculation_settings.dart';
import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/timetable_repository.dart';
import 'package:prayer_times/data/widget_payload.dart';

import 'calculated_timetable_test.dart' show minutesOf;
import 'real_places.dart';
import 'sample_timetable.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  // A fresh, empty folder for every test, standing in for the phone's storage.
  late Directory cacheDir;
  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('place_times_test');
  });
  tearDown(() => cacheDir.delete(recursive: true));

  final places = realPlaces();
  final riyadh = places.firstWhere((place) => place.id == 'saudi-1001');
  final validBody = jsonEncode(sampleTimetable().toJson());

  /// Loads times with fakes for the internet (answering [status]), the
  /// phone's [position] and its time [zone]. Downloads go into [requested].
  Future<ResolvedTimes> load({
    required Place? chosen,
    DateTime? now,
    GeoPoint? position,
    String zone = 'Europe/London',
    int status = 200,
    List<Uri>? requested,
    Calculation calculation = defaultCalculation,
  }) => loadPlaceTimes(
    chosen: chosen,
    calculation: calculation,
    now: now ?? DateTime.utc(2026, 10, 25, 12, 9),
    places: places,
    repository: TimetableRepository(
      cacheDir: cacheDir,
      fetch: (url) async {
        requested?.add(url);
        return (status: status, body: status == 200 ? validBody : '');
      },
    ),
    locate: () async => position,
    timeZoneName: () async => zone,
  );

  group('a chosen place', () {
    test('London uses the London timetable', () async {
      final requested = <Uri>[];
      final times = await load(chosen: london, requested: requested);

      expect('${requested.single}', '$apiBaseUrl/london/2026.json');
      expect(times.place, london);
    });

    test('East London Mosque uses the London timetable too', () async {
      final requested = <Uri>[];
      final times = await load(chosen: eastLondonMosque, requested: requested);

      expect('${requested.single}', '$apiBaseUrl/london/2026.json');
      expect(times.place, eastLondonMosque);
      expect(times.at, eastLondonMosque.point); // for the Qibla
    });

    test('a Saudi city uses its official timetable', () async {
      final requested = <Uri>[];
      final times = await load(chosen: riyadh, requested: requested);

      expect('${requested.single}', '$apiBaseUrl/saudi/1001/2026.json');
      expect(times.place, riyadh);
    });

    test("uses the place's own year: New Year comes first in Riyadh", () async {
      // 21:30 UTC on 31 December is already 00:30 on 1 January in Riyadh.
      final requested = <Uri>[];
      await load(
        chosen: riyadh,
        now: DateTime.utc(2026, 12, 31, 21, 30),
        requested: requested,
      );

      expect('${requested.single}', '$apiBaseUrl/saudi/1001/2027.json');
    });

    test(
      'falls back to labelled calculated times, keeping the place',
      () async {
        final saudi = await load(chosen: riyadh, status: 404);
        final uk = await load(chosen: london, status: 404);

        expect(calculatedMethodOf(saudi.timetable), CalculatedMethod.ummAlQura);
        expect(saudi.place, riyadh);
        expect(
          calculatedMethodOf(uk.timetable),
          CalculatedMethod.muslimWorldLeague,
        );
      },
    );
  });

  group('near New Year', () {
    /// A timetable with only [year]'s first and last day.
    String yearBody(String year) {
      final timetable = sampleTimetable();
      final day = timetable.days.values.first;
      return jsonEncode({
        ...timetable.toJson(),
        'days': {
          for (final date in ['$year-01-01', '$year-12-31']) date: day.toJson(),
        },
      });
    }

    /// London's times at [now], from a server that has only [published].
    Future<Timetable> london2026(
      DateTime now, {
      required Set<String> published,
      List<Uri>? requested,
    }) async {
      final times = await loadPlaceTimes(
        chosen: london,
        now: now,
        places: places,
        repository: TimetableRepository(
          cacheDir: cacheDir,
          fetch: (url) async {
            requested?.add(url);
            final year = url.pathSegments.last.split('.').first;
            return published.contains(year)
                ? (status: 200, body: yearBody(year))
                : (status: 404, body: '');
          },
        ),
        locate: () async => null,
        timeZoneName: () async => 'Europe/London',
      );
      return times.timetable;
    }

    // After the last Isha of 2026, when the user saw the countdown gone.
    final lastNight = DateTime.utc(2026, 12, 31, 18, 30);

    test('after the last Isha of the year, the next prayer is Fajr on '
        '1 January', () async {
      final timetable = await london2026(
        lastNight,
        published: {'2026', '2027'},
      );

      final next = nextPrayer(timetable, lastNight);
      expect(next?.prayer, Prayer.fajr);
      expect(next?.date, '2027-01-01');
      expect(nightAfter(timetable, '2026-12-31'), isNotNull); // midnight too
    });

    test('a next year that is not out yet leaves this one as it is', () async {
      final timetable = await london2026(lastNight, published: {'2026'});

      expect(timetable.sourceId, sampleTimetable().sourceId);
      expect(timetable.days.keys, ['2026-01-01', '2026-12-31']);
    });

    test('the rest of the year, only this year is downloaded', () async {
      final requested = <Uri>[];
      await london2026(
        DateTime.utc(2026, 11, 30, 12),
        published: {'2026', '2027'},
        requested: requested,
      );

      expect('${requested.single}', '$apiBaseUrl/london/2026.json');
    });

    test("the widgets' whole month is loaded, from its first day on", () async {
      for (var day = 1; day <= 31; day++) {
        final now = DateTime.utc(2026, 12, day, 12);
        final last = datesFrom(
          tz.getLocation('Europe/London'),
          now,
          widgetDays,
        ).last;
        if (last.startsWith('2026')) continue;
        final timetable = await london2026(now, published: {'2026', '2027'});
        expect(timetable.days, contains('2027-01-01'), reason: '$now');
      }
    });

    test('calculated times carry on into the new year too', () async {
      final times = await load(
        chosen: null,
        now: lastNight,
        position: (latitude: 53.48, longitude: -2.24), // Manchester
      );

      expect(nextPrayer(times.timetable, lastNight)?.date, '2027-01-01');
    });
  });

  group('automatic', () {
    test('without a position, says the location is unavailable', () {
      expect(load(chosen: null), throwsA(isA<LocationUnavailable>()));
    });

    test("near Riyadh, uses Riyadh's official timetable", () async {
      final requested = <Uri>[];
      final times = await load(
        chosen: null,
        position: (latitude: 24.70, longitude: 46.72),
        zone: 'Asia/Riyadh',
        requested: requested,
      );

      expect(times.place, riyadh);
      // The Qibla from where they really are, not the city's centre.
      expect(times.at, (latitude: 24.70, longitude: 46.72));
      expect('${requested.single}', '$apiBaseUrl/saudi/1001/2026.json');
    });

    test('in Manchester, calculates for that spot, with no download', () async {
      final requested = <Uri>[];
      final times = await load(
        chosen: null,
        position: (latitude: 53.4808, longitude: -2.2426),
        requested: requested,
      );

      expect(times.place, isNull);
      expect(times.at, (latitude: 53.4808, longitude: -2.2426));
      expect(
        calculatedMethodOf(times.timetable),
        CalculatedMethod.muslimWorldLeague,
      );
      expect(times.timetable.timeZone, 'Europe/London');
      expect(requested, isEmpty);
    });

    test('in the Saudi desert, calculates with Umm al-Qura', () async {
      // 154 km from the nearest listed city.
      final times = await load(
        chosen: null,
        position: (latitude: 20.0, longitude: 51.0),
        zone: 'Asia/Riyadh',
      );

      expect(times.place, isNull);
      expect(calculatedMethodOf(times.timetable), CalculatedMethod.ummAlQura);
    });

    test("uses the country's own method, by the phone's time zone", () async {
      const own = {
        'Africa/Cairo': CalculatedMethod.egyptian,
        'Africa/Tunis': CalculatedMethod.tunisia,
        'Asia/Jakarta': CalculatedMethod.indonesian,
        'Asia/Jayapura': CalculatedMethod.indonesian,
        'Asia/Kuala_Lumpur': CalculatedMethod.jakim,
        'Asia/Kuching': CalculatedMethod.jakim,
        'Asia/Makassar': CalculatedMethod.indonesian,
        'Asia/Pontianak': CalculatedMethod.indonesian,
        'Asia/Singapore': CalculatedMethod.singapore,
        'Europe/Istanbul': CalculatedMethod.turkiye,
        'Europe/Moscow': CalculatedMethod.russiaDumRf,
        // Not checked against official times: the Muslim World League.
        'America/New_York': CalculatedMethod.muslimWorldLeague,
        'Asia/Dubai': CalculatedMethod.muslimWorldLeague,
        'Europe/Lisbon': CalculatedMethod.muslimWorldLeague,
        'Europe/Paris': CalculatedMethod.muslimWorldLeague,
      };

      for (final MapEntry(key: zone, value: method) in own.entries) {
        final noon = tz.TZDateTime(tz.getLocation(zone), 2026, 10, 25, 12);
        final times = await load(
          chosen: null,
          // On the equator, where the zone's own noon is about right.
          position: (latitude: 0, longitude: noon.timeZoneOffset.inMinutes / 4),
          zone: zone,
        );
        expect(calculatedMethodOf(times.timetable), method, reason: zone);
      }
    });

    test(
      "in Tatarstan, uses its own muftiate's method, not Moscow's",
      () async {
        final kazan = await load(
          chosen: null,
          position: (latitude: 55.7961, longitude: 49.1064),
          zone: 'Europe/Moscow',
        );

        expect(calculatedMethodOf(kazan.timetable), CalculatedMethod.tatarstan);
      },
    );

    test(
      'gives Fajr and Isha within 2 minutes of the official times',
      () async {
        // Published by each country's authority; see docs/sources.md.
        const official = [
          ('Africa/Cairo', 30.0444, 31.2357, '2026-12-20', '05:13', '18:22'),
          ('Africa/Tunis', 36.8065, 10.1815, '2027-06-21', '03:08', '21:35'),
          ('Asia/Jakarta', -6.1729, 106.8187, '2026-12-19', '04:12', '19:23'),
          (
            'Asia/Kuala_Lumpur',
            3.139,
            101.6869,
            '2027-06-21',
            '05:51',
            '20:41',
          ),
          ('Asia/Singapore', 1.3521, 103.8198, '2027-06-21', '05:37', '20:28'),
          ('Europe/Istanbul', 41.0082, 28.9784, '2027-01-21', '06:48', '19:37'),
          ('Europe/Moscow', 55.7558, 37.6173, '2027-01-01', '06:39', '18:05'),
        ];

        for (final (zone, latitude, longitude, date, fajr, isha) in official) {
          final times = await load(
            chosen: null,
            now: DateTime.parse('$date 09:00Z'),
            position: (latitude: latitude, longitude: longitude),
            zone: zone,
          );
          final start = times.timetable.days[date]!.start;
          expect(
            minutesOf(start[Prayer.fajr]!),
            closeTo(minutesOf(fajr), 2),
            reason: '$zone Fajr',
          );
          expect(
            minutesOf(start[Prayer.isha]!),
            closeTo(minutesOf(isha), 2),
            reason: '$zone Isha',
          );
        }
      },
    );

    test('with a time zone the app does not know, says calculation is '
        'unavailable', () {
      expect(
        load(
          chosen: null,
          position: (latitude: 53.4808, longitude: -2.2426),
          zone: 'Not/AZone',
        ),
        throwsA(isA<CalculationUnavailable>()),
      );
    });

    test('in the Arctic, says calculation is unavailable', () {
      expect(
        load(
          chosen: null,
          position: (latitude: 80.0, longitude: 20.0),
          zone: 'Arctic/Longyearbyen',
        ),
        throwsA(isA<CalculationUnavailable>()),
      );
    });
  });

  group('the Prayer calculation choices', () {
    /// The default choices with some changed.
    Calculation choosing({
      bool officialFirst = true,
      CalculatedMethod? method,
      Map<Prayer, int> minutes = const {},
    }) => (
      officialFirst: officialFirst,
      method: method,
      custom: defaultCustomAngles,
      highLatitude: HighLatitude.automatic,
      minutes: minutes,
    );

    test('official first: London stays official whatever the method', () async {
      final times = await load(
        chosen: london,
        calculation: choosing(method: CalculatedMethod.northAmerica),
      );

      expect(isCalculated(times.timetable), isFalse);
    });

    test('official first: the chosen method fills in where there is no '
        'official timetable', () async {
      final manchester = await load(
        chosen: null,
        position: (latitude: 53.4808, longitude: -2.2426),
        calculation: choosing(method: CalculatedMethod.northAmerica),
      );
      final offline = await load(
        chosen: riyadh,
        status: 404,
        calculation: choosing(method: CalculatedMethod.karachi),
      );

      expect(
        calculatedMethodOf(manchester.timetable),
        CalculatedMethod.northAmerica,
      );
      expect(calculatedMethodOf(offline.timetable), CalculatedMethod.karachi);
    });

    test('not official first: a chosen place is calculated with the method, '
        'with no download', () async {
      final requested = <Uri>[];
      final times = await load(
        chosen: london,
        requested: requested,
        calculation: choosing(
          officialFirst: false,
          method: CalculatedMethod.northAmerica,
        ),
      );

      expect(
        calculatedMethodOf(times.timetable),
        CalculatedMethod.northAmerica,
      );
      expect(times.place, london);
      expect(requested, isEmpty);
    });

    test('not official first: automatic calculates even near Riyadh, with '
        "Saudi Arabia's own method", () async {
      final requested = <Uri>[];
      final times = await load(
        chosen: null,
        position: (latitude: 24.70, longitude: 46.72),
        zone: 'Asia/Riyadh',
        requested: requested,
        calculation: choosing(officialFirst: false),
      );

      expect(calculatedMethodOf(times.timetable), CalculatedMethod.ummAlQura);
      expect(times.place, isNull);
      expect(requested, isEmpty);
    });

    test('minute changes move the official times too, and say so', () async {
      final times = await load(
        chosen: london,
        calculation: choosing(minutes: const {Prayer.fajr: 2}),
      );

      expect(isCalculated(times.timetable), isFalse);
      expect(times.timetable.adjustments, {Prayer.fajr: 2});
      expect(
        times.timetable.days['2026-10-25']?.start[Prayer.fajr],
        '05:06', // published as 05:04
      );
    });

    test('minute changes that put the times out of order are refused', () {
      expect(
        load(
          chosen: london,
          calculation: choosing(minutes: const {Prayer.asr: 160}),
        ),
        throwsA(isA<TimesOutOfOrder>()),
      );
    });
  });
}
