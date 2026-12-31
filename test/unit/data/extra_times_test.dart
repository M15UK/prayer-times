import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';

import 'sample_timetable.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final london = sampleTimetable();

  /// "HH:mm" of [moment] on its own clock.
  String? clock(tz.TZDateTime? moment) =>
      moment == null ? null : clockTimeOf(moment);

  group('on 25 October 2026 in London', () {
    // Fajr 05:04, sunrise 06:39, Dhuhr 11:50, Maghrib 16:50; tomorrow's
    // Fajr 05:05.
    late final extras = dayExtras(london, '2026-10-25')!;

    test('Imsak is $imsakMinutesBeforeFajr minutes before Fajr, and Suhoor '
        'ends at Fajr', () {
      expect(clock(extras.imsak), '04:54');
      expect(clock(extras.suhoorEnd), '05:04');
    });

    test('the forbidden times follow sunrise, Dhuhr and Maghrib', () {
      final (:afterSunrise, :beforeDhuhr, :beforeMaghrib) = extras.forbidden;

      expect(
        (clock(afterSunrise.from), clock(afterSunrise.to)),
        (
          '06:39',
          '06:54', // 15 minutes after sunrise
        ),
      );
      expect(
        (clock(beforeDhuhr.from), clock(beforeDhuhr.to)),
        (
          '11:45', // 5 minutes before Dhuhr
          '11:50',
        ),
      );
      expect(
        (clock(beforeMaghrib.from), clock(beforeMaghrib.to)),
        (
          '16:30', // 20 minutes before Maghrib
          '16:50',
        ),
      );
    });

    test('the night runs from Maghrib to the next Fajr', () {
      // 16:50 to 05:05 is 12 hours 15 minutes: half is 6:07:30 (rounded
      // down), two thirds 8:10.
      expect(clock(extras.midnight), '22:57');
      expect(clock(extras.lastThird), '01:00');
    });
  });

  test('splits a night that crosses a clock change by the real hours', () {
    // The clocks go forward at 01:00 on 29 March 2026: Maghrib 18:35 GMT to
    // Fajr 05:05 BST is 9 hours 30 minutes, not 10 hours 30.
    Map<Prayer, String> day(String fajr, String maghrib) => {
      Prayer.fajr: fajr,
      Prayer.sunrise: '06:00',
      Prayer.dhuhr: '12:10',
      Prayer.asr: '15:30',
      Prayer.maghrib: maghrib,
      Prayer.isha: '20:00',
    };
    final spring = Timetable(
      sourceId: 'calculated-muslimWorldLeague',
      sourceName: 'Calculated',
      timeZone: 'Europe/London',
      days: {
        '2026-03-28': DayTimes(start: day('04:10', '18:35')),
        '2026-03-29': DayTimes(start: day('05:05', '19:37')),
      },
    );

    final night = nightAfter(spring, '2026-03-28')!;

    expect(clock(night.midnight), '23:20'); // 18:35 + 4:45
    expect(clock(night.lastThird), '00:55'); // 18:35 + 6:20
  });

  test('matches the night calculator the user trusts '
      '(th22-7d79b.firebaseapp.com): Maghrib to Fajr, seconds dropped', () {
    // Checked on that site on 2 December 2026: Maghrib 17:19, Fajr 04:39
    // gives midnight 10:59 pm and the last third 12:52 am (00:52:20).
    Map<Prayer, String> day(String fajr, String maghrib) => {
      Prayer.fajr: fajr,
      Prayer.sunrise: '06:00',
      Prayer.dhuhr: '11:40',
      Prayer.asr: '14:50',
      Prayer.maghrib: maghrib,
      Prayer.isha: '18:49',
    };
    final riyadh = Timetable(
      sourceId: 'umm-al-qura',
      sourceName: 'Umm al-Qura Calendar',
      timeZone: 'Asia/Riyadh',
      days: {
        '2026-12-02': DayTimes(start: day('04:38', '17:19')),
        '2026-12-03': DayTimes(start: day('04:39', '17:19')),
      },
    );

    final night = nightAfter(riyadh, '2026-12-02')!;

    expect(clock(night.midnight), '22:59');
    expect(clock(night.lastThird), '00:52');
  });

  test('has no night times when tomorrow is not in the timetable', () {
    final lastDay = dayExtras(london, '2026-10-26')!;

    expect(lastDay.midnight, isNull);
    expect(lastDay.lastThird, isNull);
    expect(nightAfter(london, '2026-10-26'), isNull);
  });

  test('has nothing for a day the timetable lacks', () {
    expect(dayExtras(london, '2026-10-27'), isNull);
  });
}
