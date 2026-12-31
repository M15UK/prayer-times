import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/adjusted_timetable.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';

import 'sample_places.dart';
import 'sample_timetable.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final english = lookupAppLocalizations(const Locale('en'));
  final arabic = lookupAppLocalizations(const Locale('ar'));
  final lunchtime = DateTime.utc(2026, 10, 25, 12, 9);

  test('alertId is different for every prayer and fits in 32 bits', () {
    final upcoming = upcomingPrayers(sampleTimetable(), lunchtime, days: 2);
    final ids = upcoming.map(alertId).toSet();

    expect(ids, hasLength(upcoming.length));
    expect(alertId(upcoming.first), 2026102503);
    // The last day of 2099 still fits in the 32 bits Android allows.
    expect(
      alertId((
        prayer: Prayer.isha,
        date: '2099-12-31',
        time: '18:00',
        at: upcoming.first.at,
      )),
      lessThan(1 << 31),
    );
  });

  group('planAlerts', () {
    test("names the prayer, its time and the place, without sunrise", () {
      final alerts = planAlerts(
        times: (timetable: sampleTimetable(), place: london, at: london.point),
        now: lunchtime,
        asr: AsrMethod.standard,
        text: english,
        is24Hour: true,
      );

      expect(alerts, hasLength(8));
      expect(alerts.first.title, 'Asr');
      expect(alerts.first.body, '14:17 · London');
      expect(alerts.first.at.toUtc(), DateTime.utc(2026, 10, 25, 14, 17));
      expect(alerts.map((alert) => alert.title), isNot(contains('Sunrise')));
    });

    test('uses the Hanafi Asr time when chosen', () {
      final alerts = planAlerts(
        times: (
          timetable: sampleTimetable(),
          place: eastLondonMosque,
          at: london.point,
        ),
        now: lunchtime,
        asr: AsrMethod.hanafi,
        text: english,
        is24Hour: true,
      );

      expect(alerts.first.body, '14:57 · East London Mosque');
      // Apart too, for the notification's large time and its place line.
      expect(alerts.first.time, '14:57');
      expect(alerts.first.detail, 'East London Mosque');
    });

    test('names your own location for calculated times, with no mark', () {
      final calculated = calculateTimetable(
        latitude: 53.4808,
        longitude: -2.2426,
        timeZone: 'Europe/London',
        year: 2026,
        method: CalculatedMethod.muslimWorldLeague,
      );

      final alerts = planAlerts(
        times: (timetable: calculated, place: null, at: london.point),
        now: lunchtime,
        asr: AsrMethod.standard,
        text: english,
        is24Hour: true,
      );

      // Ten days ahead: today's last three prayers and nine full days. Well
      // under the 64 alerts iOS keeps waiting at once.
      expect(alerts, hasLength(3 + 9 * 5));
      expect(alerts.first.body, endsWith(' · Your location'));
    });

    test('says when the times are adjusted', () {
      final adjusted = adjustTimetable(sampleTimetable(), const {
        Prayer.asr: 2,
      });

      final alerts = planAlerts(
        times: (timetable: adjusted, place: london, at: london.point),
        now: lunchtime,
        asr: AsrMethod.standard,
        text: english,
        is24Hour: true,
      );

      expect(alerts.first.body, startsWith('14:19 · ')); // published 14:17
      expect(alerts.first.body, endsWith(' · Adjusted'));
    });

    test('says when calculated times are adjusted', () {
      final calculated = calculateTimetable(
        latitude: 53.4808,
        longitude: -2.2426,
        timeZone: 'Europe/London',
        year: 2026,
        method: CalculatedMethod.muslimWorldLeague,
      );

      final alerts = planAlerts(
        times: (
          timetable: adjustTimetable(calculated, const {Prayer.asr: 2}),
          place: null,
          at: london.point,
        ),
        now: lunchtime,
        asr: AsrMethod.standard,
        text: english,
        is24Hour: true,
      );

      expect(alerts.first.body, endsWith(' · Your location · Adjusted'));
    });

    test('speaks Arabic, with the Arabic place name', () {
      // 12:00 in Riyadh, before Asr at 14:53.
      final alerts = planAlerts(
        times: (
          timetable: sampleSaudiTimetable(),
          place: riyadh,
          at: riyadh.point,
        ),
        now: DateTime.utc(2026, 10, 25, 9),
        asr: AsrMethod.standard,
        text: arabic,
        is24Hour: true,
      );

      expect(alerts.first.title, 'العصر');
      // An Arabic comma: a dot beside Arabic numerals reads as a zero (٠).
      expect(alerts.first.body, '١٤:٥٣، الرياض');
    });

    test('writes the time in 12-hour time when chosen', () {
      final alerts = planAlerts(
        times: (timetable: sampleTimetable(), place: london, at: london.point),
        now: lunchtime,
        asr: AsrMethod.standard,
        text: english,
        is24Hour: false,
      );

      expect(alerts.first.body, '2:17 PM · London');
    });
  });

  group('the choices on the Prayer alerts page', () {
    List<PrayerAlert> plan({
      Map<Prayer, AlertKind> kinds = const {},
      Map<Prayer, int> reminders = const {},
      DateTime? now,
    }) => planAlerts(
      times: (timetable: sampleTimetable(), place: london, at: london.point),
      now: now ?? lunchtime,
      asr: AsrMethod.standard,
      text: english,
      is24Hour: true,
      kinds: kinds,
      reminders: reminders,
    );

    test('a sound for every prayer by default', () {
      expect(plan().map((alert) => alert.kind), everyElement(AlertKind.sound));
      expect(plan().map((alert) => alert.reminder), everyElement(isFalse));
    });

    test('a silent alert where chosen, and none where switched off', () {
      final alerts = plan(
        kinds: {Prayer.asr: AlertKind.silent, Prayer.maghrib: AlertKind.off},
      );

      final asr = alerts.where((alert) => alert.title == 'Asr');
      expect(asr.map((alert) => alert.kind), everyElement(AlertKind.silent));
      expect(alerts.map((alert) => alert.title), isNot(contains('Maghrib')));
    });

    test('sunrise too, when switched on', () {
      final alerts = plan(kinds: {Prayer.sunrise: AlertKind.sound});

      expect(
        alerts.where((alert) => alert.title == 'Sunrise').single.body,
        '06:41 · London', // tomorrow's
      );
    });

    test('a reminder the chosen minutes before, with its own id', () {
      final alerts = plan(reminders: {Prayer.asr: 15});

      final reminder = alerts.firstWhere((alert) => alert.reminder);
      expect(reminder.title, 'Asr in 15 min');
      expect(reminder.body, '14:17 · London');
      expect(reminder.at.toUtc(), DateTime.utc(2026, 10, 25, 14, 2));
      expect(reminder.kind, AlertKind.sound);
      final ids = alerts.map((alert) => alert.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('a reminder follows its prayer: silent if it is, none if off', () {
      expect(
        plan(
          kinds: {Prayer.asr: AlertKind.silent},
          reminders: {Prayer.asr: 15},
        ).firstWhere((alert) => alert.reminder).kind,
        AlertKind.silent,
      );
      expect(
        plan(
          kinds: {Prayer.asr: AlertKind.off},
          reminders: {Prayer.asr: 15},
        ).where((alert) => alert.title.startsWith('Asr')),
        isEmpty,
      );
    });

    test('no reminder once its time has passed', () {
      // 14:10: the 15-minute reminder for 14:17 was due at 14:02.
      final alerts = plan(
        reminders: {Prayer.asr: 15},
        now: DateTime.utc(2026, 10, 25, 14, 10),
      );

      expect(alerts.first.title, 'Asr');
      expect(alerts.first.reminder, isFalse);
    });
  });
}
