import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/phone_notifications.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/full_screen_alert.dart';

import 'fake_notifications.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  const OpenedAlert asr = (
    id: 2026102503,
    payload: (
      kind: AlertKind.sound,
      title: 'Asr',
      body: '14:17 · London',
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
  );

  late FakeNotifications phone;
  late int appClosed;

  /// The full-screen alert for Asr, pushed over a home page, on a phone
  /// that is [locked] or not.
  Future<void> pumpAlert(WidgetTester tester, {required bool locked}) async {
    phone = FakeNotifications();
    appClosed = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              fullScreenAlertRoute(
                asr,
                notifications: phone,
                isLocked: () async => locked,
                closeApp: () async => appClosed++,
              ),
            ),
            child: const Text('home'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the prayer and its time, large', (tester) async {
    await pumpAlert(tester, locked: false);

    expect(find.text('Asr'), findsOneWidget);
    expect(find.text('14:17 · London'), findsOneWidget);
  });

  testWidgets('Stop takes the alert away and, on a locked phone, closes the '
      'app rather than leave it over the lock screen', (tester) async {
    await pumpAlert(tester, locked: true);

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();

    expect(phone.cancelled, [2026102503]);
    expect(appClosed, 1);
  });

  testWidgets('Snooze brings the alert back later and, on an unlocked '
      'phone, goes back to the app', (tester) async {
    await pumpAlert(tester, locked: false);

    await tester.tap(find.text('Snooze'));
    await tester.pumpAndSettle();

    expect(phone.scheduled.single.title, 'Asr');
    expect(
      phone.scheduled.single.at.difference(DateTime.now()).inMinutes,
      inInclusiveRange(9, 10),
    );
    expect(phone.cancelled, [2026102503]);
    expect(appClosed, 0);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('the back button closes it the same way', (tester) async {
    await pumpAlert(tester, locked: true);

    await tester.binding.handlePopRoute(); // the phone's back button
    await tester.pumpAndSettle();

    expect(appClosed, 1);
  });
}
