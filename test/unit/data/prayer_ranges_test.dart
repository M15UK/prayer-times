import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/prayer_ranges.dart';
import 'package:prayer_times/data/timetable.dart';

import 'sample_timetable.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final london = sampleTimetable();

  /// A moment on London's clock (GMT on these days).
  DateTime at(int day, int hour, int minute) =>
      DateTime.utc(2026, 10, day, hour, minute);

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

  group('the current prayer', () {
    test('is Dhuhr at lunchtime, until Asr', () {
      final now = currentPrayer(london, at(25, 12, 9));

      expect(now?.prayer, Prayer.dhuhr);
      expect(
        now?.end.millisecondsSinceEpoch,
        at(25, 14, 17).millisecondsSinceEpoch,
      );
    });

    test('is still Dhuhr after the standard Asr when Hanafi is chosen', () {
      expect(currentPrayer(london, at(25, 14, 30))?.prayer, Prayer.asr);
      expect(
        currentPrayer(london, at(25, 14, 30), asr: AsrMethod.hanafi)?.prayer,
        Prayer.dhuhr,
      );
    });

    test('is none between sunrise and Dhuhr', () {
      expect(currentPrayer(london, at(25, 9, 0)), isNull);
    });

    test('is Isha in the evening, until Islamic midnight', () {
      final now = currentPrayer(london, at(25, 19, 0));

      expect(now?.prayer, Prayer.isha);
      expect(
        now?.end.millisecondsSinceEpoch,
        at(25, 22, 57).millisecondsSinceEpoch,
      );
    });

    test('is Fajr the next morning, until sunrise', () {
      final now = currentPrayer(london, at(26, 5, 30));

      expect(now?.prayer, Prayer.fajr);
      expect(
        now?.end.millisecondsSinceEpoch,
        at(26, 6, 41).millisecondsSinceEpoch,
      );
    });
  });

  group('the prayer that ended last', () {
    test('is Isha from midnight until Fajr, across the calendar day', () {
      final midnight = prayerEnd(london, '2026-10-25', Prayer.isha);

      for (final now in [at(25, 23, 30), at(26, 4, 0)]) {
        final ended = lastEnded(london, now);
        expect(ended?.prayer, Prayer.isha);
        expect(
          ended?.end.millisecondsSinceEpoch,
          midnight?.millisecondsSinceEpoch,
        );
      }
      expect(currentPrayer(london, at(26, 4, 0)), isNull);
    });

    test('is Fajr, ended at sunrise, until Dhuhr starts', () {
      final ended = lastEnded(london, at(26, 9, 0));

      expect(ended?.prayer, Prayer.fajr);
      expect(
        ended?.end.millisecondsSinceEpoch,
        at(26, 6, 41).millisecondsSinceEpoch,
      );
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
    // 23:59:30 BST on 20 June.
    final lateIsha = DateTime.utc(2026, 6, 20, 22, 59, 30);

    test('gives Isha no end, rather than one before it starts', () {
      expect(prayerEnd(north, '2026-06-20', Prayer.isha), isNull);
    });

    test('never says Isha has ended', () {
      for (final now in [DateTime.utc(2026, 6, 20, 22, 50), lateIsha]) {
        expect(lastEnded(north, now)?.prayer, isNot(Prayer.isha));
      }
    });
  });
}
