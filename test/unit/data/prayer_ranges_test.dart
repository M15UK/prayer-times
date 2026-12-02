import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/prayer_ranges.dart';
import 'package:prayer_times/data/timetable.dart';

import 'sample_timetable.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final london = sampleTimetable();

  group('each prayer ends', () {
    String? end(Prayer prayer, {AsrMethod asr = AsrMethod.standard}) =>
        switch (prayerEnd(london, '2026-10-25', prayer, asr: asr)) {
          final moment? => clockTimeOf(moment),
          null => null,
        };

    test('Fajr at sunrise, Dhuhr at Asr, Asr at Maghrib, Maghrib at Isha', () {
      expect(end(Prayer.fajr), '06:39');
      expect(end(Prayer.dhuhr), '14:17');
      expect(end(Prayer.asr), '16:50');
      expect(end(Prayer.maghrib), '18:17');
    });

    test('Dhuhr at the Hanafi Asr when that is chosen', () {
      expect(end(Prayer.dhuhr, asr: AsrMethod.hanafi), '14:57');
    });

    test('Isha at Islamic midnight', () {
      expect(end(Prayer.isha), '22:57');
    });

    test('sunrise is not a prayer, so has no end', () {
      expect(end(Prayer.sunrise), isNull);
    });

    test('Isha has no end on a last day with no tomorrow to measure to', () {
      expect(prayerEnd(london, '2026-10-26', Prayer.isha), isNull);
    });
  });

  group('a far-north summer night shorter than Isha leaves', () {
    // Maghrib 23:00, Isha 23:59, Fajr 00:30: midnight (23:45) would come
    // before Isha even starts.
    Map<Prayer, String> day() => {
      Prayer.fajr: '00:30',
      Prayer.sunrise: '02:30',
      Prayer.dhuhr: '12:45',
      Prayer.asr: '17:30',
      Prayer.maghrib: '23:00',
      Prayer.isha: '23:59',
    };
    final north = Timetable(
      sourceId: 'calculated-muslimWorldLeague',
      sourceName: 'Calculated',
      timeZone: 'Europe/London',
      days: {
        '2026-06-20': DayTimes(start: day()),
        '2026-06-21': DayTimes(start: day()),
      },
    );

    test('gives Isha no end, rather than one before it starts', () {
      expect(prayerEnd(north, '2026-06-20', Prayer.isha), isNull);
    });
  });
}
