import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/dnd_plan.dart';
import 'package:prayer_times/data/timetable.dart';

import 'sample_timetable.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final london = sampleTimetable();

  test('silences the phone from a minute after each prayer (its alert '
      'sounds first) for the chosen minutes, not at sunrise', () {
    final windows = planDnd(
      london,
      DateTime.utc(2026, 10, 25, 12, 30), // Dhuhr's window ended at 12:10
      minutes: 20,
    );

    // Asr, Maghrib and Isha today, then all five tomorrow.
    expect(windows, hasLength(8));
    expect(windows.first.start.toUtc(), DateTime.utc(2026, 10, 25, 14, 18));
    expect(windows.first.end.toUtc(), DateTime.utc(2026, 10, 25, 14, 38));
    expect(
      windows.map((window) => window.start.toUtc()),
      isNot(contains(DateTime.utc(2026, 10, 26, 6, 42))), // sunrise
    );
  });

  test('includes the window the phone is already in', () {
    final windows = planDnd(
      london,
      DateTime.utc(2026, 10, 25, 14, 30), // 13 minutes into Asr
      minutes: 20,
    );

    expect(windows.first.start.toUtc(), DateTime.utc(2026, 10, 25, 14, 18));
  });

  test('uses the Hanafi Asr when chosen', () {
    final windows = planDnd(
      london,
      DateTime.utc(2026, 10, 25, 12, 30),
      minutes: 20,
      asr: AsrMethod.hanafi,
    );

    expect(windows.first.start.toUtc(), DateTime.utc(2026, 10, 25, 14, 58));
  });
}
