import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/alert_payload.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/phone_notifications.dart';
import 'package:prayer_times/data/prayer_alerts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  // The plugin's own line to Android, answered here instead of by a phone.
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  late List<MethodCall> calls;

  /// Pretends to be an Android phone that does or doesn't allow [exact]
  /// timing, recording every call the plugin makes.
  void pretendAndroid({
    required bool exact,
    List<int> pending = const [],
    Map<dynamic, dynamic>? launchedBy,
  }) {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'canScheduleExactNotifications' => exact,
            'pendingNotificationRequests' => [
              for (final id in pending)
                {'id': id, 'title': 'Asr', 'body': '', 'payload': null},
            ],
            'getNotificationAppLaunchDetails' => launchedBy,
            'requestFullScreenIntentPermission' ||
            'hasNotificationPolicyAccess' ||
            'requestNotificationPolicyAccess' => true,
            _ => null,
          };
        });
  }

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  /// An alert [minutes] from now (negative: already past).
  PrayerAlert alertIn(int minutes, int id) => (
    id: id,
    at: tz.TZDateTime.now(tz.getLocation('Europe/London'))
        .add(Duration(minutes: minutes)),
    title: 'Asr',
    body: '14:17 · London',
    time: '14:17',
    detail: 'London',
    kind: AlertKind.sound,
    reminder: false,
  );

  const delivery = (
    snoozeMinutes: 10,
    fullScreen: false,
    labels: (
      stop: 'Stop',
      snooze: 'Snooze',
      soundChannel: 'Prayer alerts',
      silentChannel: 'Silent prayer alerts',
      reminderChannel: 'Prayer reminders',
    ),
  );

  /// The same alert as a reminder, or silent.
  PrayerAlert reminderOf(PrayerAlert alert, int id) => (
    id: id,
    at: alert.at,
    title: 'Asr in 15 min',
    body: alert.body,
    time: alert.time,
    detail: alert.detail,
    kind: AlertKind.sound,
    reminder: true,
  );
  PrayerAlert silentOf(PrayerAlert alert) => (
    id: alert.id,
    at: alert.at,
    title: alert.title,
    body: alert.body,
    time: alert.time,
    detail: alert.detail,
    kind: AlertKind.silent,
    reminder: false,
  );

  group("on Android, the app's own code shows the alerts", () {
    // The app's own line to its Android code (MainActivity.kt).
    const ours = MethodChannel('com.mesharialsadoun.prayer_times/alerts');
    late List<MethodCall> sent;

    setUp(() {
      sent = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ours, (call) async {
            sent.add(call);
            return null;
          });
    });
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ours, null),
    );

    /// The alerts handed over by the last replaceAlerts call.
    List<Map<String, dynamic>> handedOver() =>
        (jsonDecode(sent.last.arguments as String) as List)
            .cast<Map<String, dynamic>>();

    test('takes away the alerts the old version left waiting, then hands '
        'over each alert still to come with what it shows', () async {
      pretendAndroid(exact: true, pending: [5, 2026102528]);
      final asr = alertIn(60, 2026102603);

      await PhoneNotifications().replaceAll([alertIn(-1, 1), asr], delivery);

      expect(
        calls
            .where((call) => call.method == 'cancel')
            .map((call) => call.arguments['id']),
        [5, 2026102528],
      );
      expect(calls.where((call) => call.method == 'zonedSchedule'), isEmpty);
      expect(sent.single.method, 'replaceAlerts');
      final [alert] = handedOver();
      expect(alert['id'], 2026102603);
      expect(alert['at'], asr.at.millisecondsSinceEpoch);
      final payload = decodePayload(alert['payload'] as String);
      expect(payload?.title, 'Asr');
      expect(payload?.time, '14:17');
      expect(payload?.detail, 'London');
      expect(payload?.snoozeMinutes, 10);
      expect(payload?.labels.stop, 'Stop');
      expect(payload?.overLockScreen, isFalse);
    });

    test('shows prayer alerts full screen when chosen, but never reminders '
        'or silent alerts', () async {
      pretendAndroid(exact: true);
      final asr = alertIn(60, 2026102603);

      await PhoneNotifications().replaceAll(
        [asr, reminderOf(asr, 2026102553), silentOf(alertIn(90, 2026102604))],
        (snoozeMinutes: 10, fullScreen: true, labels: delivery.labels),
      );

      expect(
        handedOver().map(
          (alert) => decodePayload(alert['payload'] as String)?.overLockScreen,
        ),
        [true, false, false],
      );
    });

    test('sets a snoozed alert, and takes an alert away', () async {
      pretendAndroid(exact: true);
      final phone = PhoneNotifications();

      await phone.schedule(alertIn(10, 2026102528), delivery);
      await phone.cancel(2026102503);

      expect(sent.map((call) => call.method), ['scheduleAlert', 'cancelAlert']);
      final snoozed = jsonDecode(sent.first.arguments as String) as Map;
      expect(snoozed['id'], 2026102528);
      expect(sent.last.arguments, 2026102503);
      expect(calls.where((call) => call.method == 'zonedSchedule'), isEmpty);
    });
  });

  group('a tapped alert', () {
    final asrPayload = encodePayload((
      kind: AlertKind.sound,
      title: 'Asr',
      body: '14:17 · London',
      time: '14:17',
      detail: 'London',
      snoozeMinutes: 10,
      overLockScreen: true,
      labels: delivery.labels,
    ));

    test('says which alert opened the app over the lock screen', () async {
      pretendAndroid(
        exact: true,
        launchedBy: {
          'notificationLaunchedApp': true,
          'notificationResponse': {
            'notificationId': 2026102503,
            'notificationResponseType': 0,
            'payload': asrPayload,
          },
        },
      );

      final opened = await PhoneNotifications().openedFrom();

      expect(opened?.id, 2026102503);
      expect(opened?.payload.title, 'Asr');
    });

    test('says none when the app was opened normally', () async {
      pretendAndroid(
        exact: true,
        launchedBy: {'notificationLaunchedApp': false},
      );

      expect(await PhoneNotifications().openedFrom(), isNull);
    });
  });

  test('asks Android for full screen and Do Not Disturb access', () async {
    pretendAndroid(exact: true);
    final phone = PhoneNotifications();

    expect(await phone.askFullScreen(), isTrue);
    expect(await phone.hasDndAccess(), isTrue);
    expect(await phone.askDndAccess(), isTrue);
  });

  group('on iPhone, the notifications plugin still sets them', () {
    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      IOSFlutterLocalNotificationsPlugin.registerWith();
    });

    void pretendIPhone({List<int> pending = const []}) {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'pendingNotificationRequests' => [
                for (final id in pending)
                  {'id': id, 'title': 'Asr', 'body': '', 'payload': null},
              ],
              _ => null,
            };
          });
    }

    test('cancels the waiting alerts but not a snoozed one whose time still '
        'alerts, then sets each alert still to come', () async {
      // 2026102528 is a snoozed Asr (slot 3); Asr (2026102603) still alerts.
      pretendIPhone(pending: [5, 2026102528]);

      await PhoneNotifications().replaceAll([
        alertIn(-1, 1),
        alertIn(60, 2),
        alertIn(120, 2026102603),
      ], delivery);

      expect(
        calls
            .where((call) => call.method == 'cancel')
            .map((call) => call.arguments), // the id alone on iPhone
        [5],
      );
      expect(
        calls
            .where((call) => call.method == 'zonedSchedule')
            .map((call) => call.arguments['id']),
        [2, 2026102603],
      );
    });
  });
}
