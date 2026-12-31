import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/calculation_settings.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_language.dart';
import 'package:prayer_times/main.dart';

import '../unit/data/sample_places.dart';
import '../unit/data/sample_timetable.dart';
import 'fake_notifications.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('started by a full-screen alert, shows only the alert, never '
      'the home screen over the lock screen', (tester) async {
    await tester.pumpWidget(
      PrayerTimesApp(
        loadTimes: (chosen, _) async => (
          timetable: sampleTimetable(),
          place: chosen ?? london,
          at: london.point,
        ),
        place: ValueNotifier(london),
        places: samplePlaces,
        display: DisplaySettings(),
        calculation: CalculationSettings(),
        alertSettings: AlertSettings(),
        asrMethod: ValueNotifier(AsrMethod.standard),
        language: ValueNotifier(AppLanguage.phone),
        alerts: ValueNotifier(PrayerAlerts.on),
        notifications: FakeNotifications(),
        openedWith: const (
          id: 2026102503,
          payload: (
            kind: AlertKind.sound,
            title: 'Asr',
            body: '14:17 · London',
            time: '14:17',
            detail: 'London',
            snoozeMinutes: 10,
            overLockScreen: true,
            labels: (
              stop: 'Stop',
              snooze: 'Snooze',
              soundChannel: 'Prayer alerts',
              silentChannel: 'Silent prayer alerts',
              reminderChannel: 'Prayer reminders',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('ASR'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsNothing); // home is underneath
  });
}
