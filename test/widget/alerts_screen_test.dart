import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/alerts_screen.dart';

import 'fake_notifications.dart';

void main() {
  /// The Prayer alerts page with fresh choices and the pretend [phone].
  Future<AlertSettings> pumpAlerts(
    WidgetTester tester, {
    FakeNotifications? phone,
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
        home: AlertsScreen(
          settings: settings,
          notifications: phone ?? FakeNotifications(),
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

  testWidgets("chooses each time's alert: sound, silent or off", (
    tester,
  ) async {
    final settings = await pumpAlerts(tester);

    await tester.tap(inRow(Prayer.fajr, 'Silent'));
    await tester.pump();
    await tester.tap(inRow(Prayer.sunrise, 'Sound'));
    await tester.pump();

    expect(settings.kinds.value, {
      Prayer.fajr: AlertKind.silent,
      Prayer.sunrise: AlertKind.sound,
    });
  });

  testWidgets('chooses a reminder before a prayer, but not for a time that '
      'is off', (tester) async {
    final settings = await pumpAlerts(tester);
    expect(inRow(Prayer.sunrise, 'No reminder'), findsNothing); // off

    await pick(tester, rowOf(Prayer.asr), 'No reminder', '15 min before');

    expect(settings.reminders.value, {Prayer.asr: 15});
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

    expect(find.text('إعدادات التنبيهات'), findsOneWidget);
    expect(inRow(Prayer.fajr, 'صامت'), findsOneWidget);
  });
}
