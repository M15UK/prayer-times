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

/// Starts the whole app with the phone set to [phoneLanguage] and the app's
/// own Language setting at [chosen].
Future<void> pumpApp(
  WidgetTester tester, {
  required String phoneLanguage,
  AppLanguage chosen = AppLanguage.phone,
  DisplaySettings? display,
}) async {
  tester.platformDispatcher.localesTestValue = [Locale(phoneLanguage)];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);

  await tester.pumpWidget(
    PrayerTimesApp(
      loadTimes: (chosen, _) async => (
        timetable: sampleTimetable(),
        place: chosen ?? london,
        at: london.point,
      ),
      place: ValueNotifier(london),
      places: samplePlaces,
      display: display ?? DisplaySettings(),
      calculation: CalculationSettings(),
      alertSettings: AlertSettings(),
      asrMethod: ValueNotifier(AsrMethod.standard),
      language: ValueNotifier(chosen),
      alerts: ValueNotifier(PrayerAlerts.on),
      notifications: FakeNotifications(),
    ),
  );
  // Two frames, not pumpAndSettle: the countdown ticks every second, so the
  // screen never "settles".
  await tester.pump();
  await tester.pump();
}

/// Checks the first tab is named [title] and the layout reads in
/// [direction].
void expectTitle(String title, TextDirection direction, WidgetTester tester) {
  final titleFinder = find.byTooltip(title);
  expect(titleFinder, findsOneWidget);
  expect(Directionality.of(tester.element(titleFinder)), direction);
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('follows an English phone by default', (tester) async {
    await pumpApp(tester, phoneLanguage: 'en');

    expectTitle('Times', TextDirection.ltr, tester);
  });

  testWidgets('follows an Arabic phone by default', (tester) async {
    await pumpApp(tester, phoneLanguage: 'ar');

    expectTitle('الأوقات', TextDirection.rtl, tester);
  });

  testWidgets('falls back to English on a phone in another language', (
    tester,
  ) async {
    await pumpApp(tester, phoneLanguage: 'fr');

    expectTitle('Times', TextDirection.ltr, tester);
  });

  testWidgets('uses Arabic when chosen, even on an English phone', (
    tester,
  ) async {
    await pumpApp(tester, phoneLanguage: 'en', chosen: AppLanguage.arabic);

    expectTitle('الأوقات', TextDirection.rtl, tester);
  });

  testWidgets('uses English when chosen, even on an Arabic phone', (
    tester,
  ) async {
    await pumpApp(tester, phoneLanguage: 'ar', chosen: AppLanguage.english);

    expectTitle('Times', TextDirection.ltr, tester);
  });

  testWidgets('switches to Arabic from the Display page', (tester) async {
    await pumpApp(tester, phoneLanguage: 'en');

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.tap(find.text('Display'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('العربية'));
    await tester.pump();

    // The page itself turns Arabic and right-to-left straight away.
    expect(find.text('اللغة'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('اللغة'))),
      TextDirection.rtl,
    );
  });
}
