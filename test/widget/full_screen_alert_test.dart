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
  );

  late FakeNotifications phone;
  late int appClosed;

  /// The full-screen alert for Asr, pushed over a home page, on a phone
  /// that is [locked] or not.
  Future<void> pumpAlert(
    WidgetTester tester, {
    required bool locked,
    OpenedAlert alert = asr,
  }) async {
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
                alert,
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
    // Not pumpAndSettle: the page's one-minute line would run it to the end.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets("shows the prayer's name in calligraphy, its name, its time "
      'large, and the place', (tester) async {
    await pumpAlert(tester, locked: false);

    expect(find.text('العصر'), findsOneWidget);
    expect(find.text('ASR'), findsOneWidget);
    expect(find.text('14:17'), findsOneWidget);
    expect(find.text('London'), findsOneWidget);
  });

  testWidgets('closes itself after a minute: the app too on a locked phone, '
      'leaving the alert in the notification list', (tester) async {
    await pumpAlert(tester, locked: true);

    await tester.pump(const Duration(seconds: 55));
    expect(appClosed, 0);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(appClosed, 1);
    expect(phone.cancelled, isEmpty);
  });

  testWidgets('after a minute on an unlocked phone, goes back to the app', (
    tester,
  ) async {
    await pumpAlert(tester, locked: false);

    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(appClosed, 0);
  });

  testWidgets('closed early by Stop, it never closes a second time', (
    tester,
  ) async {
    await pumpAlert(tester, locked: true);

    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(minutes: 2));
    await tester.pumpAndSettle();

    expect(appClosed, 1);
  });

  testWidgets('with animations off, everything shows at once and still '
      'closes after a minute', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpAlert(tester, locked: true);

    expect(find.text('14:17'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(appClosed, 1);
  });

  testWidgets("writes Sunrise's ق with its dots: the font drops them at the "
      'end of a word unless it is told to join', (tester) async {
    await pumpAlert(
      tester,
      locked: false,
      alert: (id: 2026102501, payload: asr.payload),
    );

    expect(find.text('الشروق\u200d'), findsOneWidget);
  });

  testWidgets('in Arabic, the calligraphy is the name, so it is not '
      'repeated', (tester) async {
    await pumpAlert(
      tester,
      locked: false,
      alert: (
        id: asr.id,
        payload: (
          kind: asr.payload.kind,
          title: 'العصر',
          body: '14:17 · لندن',
          time: '14:17',
          detail: 'لندن',
          snoozeMinutes: 10,
          overLockScreen: true,
          labels: asr.payload.labels,
        ),
      ),
    );

    expect(find.text('العصر'), findsOneWidget);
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

  testWidgets('closes even when the phone refuses to take the alert away', (
    tester,
  ) async {
    await pumpAlert(tester, locked: true);
    phone.cancelFails = true;

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();

    expect(appClosed, 1);
  });

  testWidgets('the back button closes it the same way', (tester) async {
    await pumpAlert(tester, locked: true);

    await tester.binding.handlePopRoute(); // the phone's back button
    await tester.pumpAndSettle();

    expect(appClosed, 1);
  });
}
