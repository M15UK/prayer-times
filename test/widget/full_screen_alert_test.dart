import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/phone_notifications.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/alert_sky.dart';
import 'package:prayer_times/screens/clock_text.dart';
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
    Locale locale = const Locale('en'),
  }) async {
    phone = FakeNotifications();
    appClosed = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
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

  for (final size in const [Size(411, 960), Size(360, 640), Size(750, 832)]) {
    testWidgets("sits on Asr's painting, its ridge line on the horizon where "
        'the minute line runs (${size.width.toInt()} wide)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpAlert(tester, locked: false);
      final asset = skyOf(Prayer.asr, Brightness.light).picture;
      final painting = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              switch (widget.image) {
                    ResizeImage(:final imageProvider) => imageProvider,
                    final image => image,
                  } ==
                  AssetImage(asset),
        ),
      );

      // It covers the whole page, never squashed or stretched.
      expect(painting.top, lessThanOrEqualTo(0));
      expect(painting.bottom, greaterThanOrEqualTo(size.height));
      expect(painting.left, lessThanOrEqualTo(0));
      expect(painting.right, greaterThanOrEqualTo(size.width));
      expect(
        painting.height / painting.width,
        closeTo(alertPictureAspect, 0.01),
      );
      expect(
        painting.top + alertRidge * painting.height,
        closeTo(size.height * horizonAt, 1),
      );
    });
  }

  testWidgets('fits above the horizon on a phone turned sideways, '
      'shrinking rather than spilling over', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.reset);
    await pumpAlert(tester, locked: false);

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text('London')).bottom,
      lessThanOrEqualTo(360 * horizonAt),
    );
  });

  for (final (locale, shown, time) in const [
    (Locale('ar'), '٢:١٧ م', '٢:١٧'),
    (Locale('en'), '2:17 PM', '2:17'),
    (Locale('en'), '14:17', '14:17'),
  ]) {
    testWidgets('shows "$shown" as $time: the numbers only, with no AM or PM, '
        'in their usual font', (tester) async {
      await pumpAlert(
        tester,
        locked: false,
        locale: locale,
        alert: (
          id: asr.id,
          payload: (
            kind: asr.payload.kind,
            title: asr.payload.title,
            body: asr.payload.body,
            time: shown,
            detail: asr.payload.detail,
            snoozeMinutes: 10,
            overLockScreen: true,
            labels: asr.payload.labels,
          ),
        ),
      );
      final clock = tester.widget<ClockText>(find.byType(ClockText));

      expect(clock.time, time);
      expect(clock.style?.fontFamily, isNull);
    });
  }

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

  testWidgets("writes Sunrise's ق whole, with its tail and its dots: the "
      "font's alternate ق, as its usual end-of-word ق has no dots", (
    tester,
  ) async {
    await pumpAlert(
      tester,
      locked: false,
      alert: (id: 2026102501, payload: asr.payload),
    );
    final name = tester.widget<Text>(find.text('الشروق'));

    expect(name.style?.fontFeatures, contains(const FontFeature('jalt')));
  });

  testWidgets('leaves the other names as the font draws them', (tester) async {
    await pumpAlert(tester, locked: false);

    expect(
      tester.widget<Text>(find.text('العصر')).style?.fontFeatures ?? const [],
      isEmpty,
    );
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
