import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/alerts_screen.dart';

import 'alert_permission_test.dart' show notificationsBlocked;
import 'fake_notifications.dart';

void main() {
  /// The Prayer alerts page with fresh choices and the pretend [phone].
  Future<AlertSettings> pumpAlerts(
    WidgetTester tester, {
    FakeNotifications? phone,
    ValueNotifier<PrayerAlerts>? alerts,
    Locale locale = const Locale('en'),
  }) async {
    // A tall screen, so the whole page is built without scrolling.
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = AlertSettings();
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AlertsScreen(
            settings: settings,
            alerts: alerts ?? ValueNotifier(PrayerAlerts.on),
            notifications: phone ?? FakeNotifications(),
            times: const {Prayer.fajr: '05:04', Prayer.asr: '14:17'},
          ),
        ),
      ),
    );
    return settings;
  }

  /// The row for [prayer].
  Finder rowOf(Prayer prayer) => find.byKey(Key('alert-${prayer.name}'));

  Finder inRow(Prayer prayer, String text) =>
      find.descendant(of: rowOf(prayer), matching: find.text(text));

  /// Opens the menu showing [current] in [where] and picks [choice].
  Future<void> pick(
    WidgetTester tester,
    Finder where,
    String current,
    String choice,
  ) async {
    await tester.tap(find.descendant(of: where, matching: find.text(current)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(choice).last);
    await tester.pumpAndSettle();
  }

  /// Opens [prayer]'s card, to choose its alert and reminder.
  Future<void> openCard(WidgetTester tester, Prayer prayer) async {
    await tester.tap(rowOf(prayer));
    await tester.pumpAndSettle();
  }

  Finder inSheet(String text) =>
      find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

  Future<void> closeSheet(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
  }

  testWidgets("shows each time's card with today's time and its alert", (
    tester,
  ) async {
    await pumpAlerts(tester);

    expect(inRow(Prayer.asr, '14:17'), findsOneWidget);
    expect(inRow(Prayer.asr, 'Sound'), findsOneWidget);
    expect(inRow(Prayer.sunrise, 'Off'), findsOneWidget); // off at first
  });

  testWidgets("chooses each time's alert: sound, silent or off", (
    tester,
  ) async {
    final settings = await pumpAlerts(tester);

    await openCard(tester, Prayer.fajr);
    await tester.tap(inSheet('Silent'));
    await tester.pump();
    await closeSheet(tester);
    await openCard(tester, Prayer.sunrise);
    await tester.tap(inSheet('Sound'));
    await tester.pump();
    await closeSheet(tester);

    expect(settings.kinds.value, {
      Prayer.fajr: AlertKind.silent,
      Prayer.sunrise: AlertKind.sound,
    });
    expect(inRow(Prayer.fajr, 'Silent'), findsOneWidget);
  });

  testWidgets('chooses a reminder before a prayer, but not for a time that '
      'is off, and shows it on the card', (tester) async {
    final settings = await pumpAlerts(tester);
    await openCard(tester, Prayer.sunrise);
    expect(inSheet('No reminder'), findsNothing); // off
    await closeSheet(tester);

    await openCard(tester, Prayer.asr);
    await pick(
      tester,
      find.byType(BottomSheet),
      'No reminder',
      '15 min before',
    );
    await closeSheet(tester);

    expect(settings.reminders.value, {Prayer.asr: 15});
    expect(inRow(Prayer.asr, '14:17, 15 min before'), findsOneWidget);
  });

  group('the prayer alerts switch', () {
    final alertsSwitch = find.widgetWithText(SwitchListTile, 'Prayer alerts');

    testWidgets('is on until switched off, and switching it on asks the '
        'phone', (tester) async {
      final phone = FakeNotifications();
      final alerts = ValueNotifier(PrayerAlerts.askFirst);
      await pumpAlerts(tester, phone: phone, alerts: alerts);

      expect(tester.widget<SwitchListTile>(alertsSwitch).value, isTrue);

      await tester.tap(alertsSwitch);
      await tester.pump();
      expect(alerts.value, PrayerAlerts.off);

      await tester.tap(alertsSwitch);
      await tester.pump();
      expect(phone.asked, ['notify']);
      expect(alerts.value, PrayerAlerts.on);
    });

    testWidgets('stays off, and says why, if the phone blocks '
        'notifications', (tester) async {
      final alerts = ValueNotifier(PrayerAlerts.off);
      await pumpAlerts(
        tester,
        phone: FakeNotifications(allowed: false),
        alerts: alerts,
      );

      await tester.tap(alertsSwitch);
      await tester.pump();

      expect(alerts.value, PrayerAlerts.off);
      expect(find.text(notificationsBlocked), findsOneWidget);
    });
  });

  testWidgets('chooses how long Snooze waits', (tester) async {
    final settings = await pumpAlerts(tester);

    await pick(tester, find.byKey(const Key('snooze')), '10 min', '5 min');

    expect(settings.snoozeMinutes.value, 5);
  });

  group('Do Not Disturb', () {
    final dndSwitch = find.widgetWithText(
      SwitchListTile,
      'Do Not Disturb at prayer',
    );

    testWidgets('switches on once Android allows it, and its length can '
        'then be chosen', (tester) async {
      final phone = FakeNotifications();
      final settings = await pumpAlerts(tester, phone: phone);

      await tester.tap(dndSwitch);
      await tester.pumpAndSettle();
      expect(phone.asked, ['dnd access']);
      expect(settings.dnd.value, isTrue);

      await pick(
        tester,
        find.byKey(const Key('dndMinutes')),
        '20 min',
        '30 min',
      );
      expect(settings.dndMinutes.value, 30);
    });

    testWidgets("doesn't ask again when it is already allowed", (tester) async {
      final phone = FakeNotifications(dndAccess: true);
      final settings = await pumpAlerts(tester, phone: phone);

      await tester.tap(dndSwitch);
      await tester.pumpAndSettle();

      expect(phone.asked, isEmpty);
      expect(settings.dnd.value, isTrue);
    });

    testWidgets('stays off, and says why, if access is not allowed', (
      tester,
    ) async {
      final settings = await pumpAlerts(
        tester,
        phone: FakeNotifications(dndAfterAsking: false),
      );

      await tester.tap(dndSwitch);
      await tester.pumpAndSettle();

      expect(settings.dnd.value, isFalse);
      expect(
        find.text("Do Not Disturb access wasn't allowed, so it stays off."),
        findsOneWidget,
      );
    });
  });

  group('full-screen alert', () {
    final fullScreenSwitch = find.widgetWithText(
      SwitchListTile,
      'Full-screen alert',
    );

    testWidgets('switches on once Android allows it', (tester) async {
      final phone = FakeNotifications();
      final settings = await pumpAlerts(tester, phone: phone);

      await tester.tap(fullScreenSwitch);
      await tester.pumpAndSettle();

      expect(phone.asked, ['full screen']);
      expect(settings.fullScreen.value, isTrue);
    });

    testWidgets('stays off, and says the normal alert still comes, if not '
        'allowed', (tester) async {
      final settings = await pumpAlerts(
        tester,
        phone: FakeNotifications(fullScreenAllowed: false),
      );

      await tester.tap(fullScreenSwitch);
      await tester.pumpAndSettle();

      expect(settings.fullScreen.value, isFalse);
      expect(
        find.text(
          "Android didn't allow full-screen alerts. You'll still get the "
          'normal alert.',
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('speaks Arabic', (tester) async {
    await pumpAlerts(tester, locale: const Locale('ar'));

    expect(find.text('تنبيهات الصلاة'), findsOneWidget);
    expect(inRow(Prayer.fajr, 'صوت'), findsOneWidget);
  });
}
