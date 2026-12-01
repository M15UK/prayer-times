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

  Iterable<MethodCall> scheduled() =>
      calls.where((call) => call.method == 'zonedSchedule');

  Map<dynamic, dynamic> detailsOf(MethodCall call) =>
      call.arguments['platformSpecifics'] as Map<dynamic, dynamic>;

  test('checks exact timing first, cancels the waiting alerts but not a '
      'snoozed one, then sets each alert still to come', () async {
    // 2026102528 is a snoozed Asr (slot 3); Asr (2026102603) still alerts.
    pretendAndroid(exact: true, pending: [5, 2026102528]);

    await PhoneNotifications().replaceAll([
      alertIn(-1, 1),
      alertIn(60, 2),
      alertIn(120, 2026102603),
    ], delivery);

    expect(calls.map((call) => call.method), [
      'canScheduleExactNotifications',
      'pendingNotificationRequests',
      'cancel',
      'zonedSchedule',
      'zonedSchedule',
    ]);
    expect(
      calls.singleWhere((call) => call.method == 'cancel').arguments['id'],
      5,
    );
    expect(scheduled().map((call) => call.arguments['id']), [2, 2026102603]);
    expect(
      scheduled().map((call) => detailsOf(call)['scheduleMode']),
      everyElement('exactAllowWhileIdle'),
    );
    expect(scheduled().first.arguments['body'], '14:17 · London');
  });

  test('uses inexact timing when the phone does not allow exact', () async {
    pretendAndroid(exact: false);

    await PhoneNotifications().replaceAll([alertIn(60, 2)], delivery);

    expect(
      detailsOf(scheduled().single)['scheduleMode'],
      'inexactAllowWhileIdle',
    );
  });

  test('a prayer alert is big, with Stop and Snooze, '
      'and carries what Snooze needs', () async {
    pretendAndroid(exact: true);

    await PhoneNotifications().replaceAll([alertIn(60, 2)], delivery);

    final call = scheduled().single;
    final details = detailsOf(call);
    expect(details['channelId'], 'prayer_alerts');
    expect(details['channelName'], 'Prayer alerts');
    expect(details['playSound'], isTrue);
    // Shown on the lock screen as the phone's own privacy setting allows.
    expect(details['visibility'], NotificationVisibility.private.index);
    expect(details['fullScreenIntent'], isFalse);
    expect((details['actions'] as List).map((action) => action['title']), [
      'Stop',
      'Snooze',
    ]);
    final payload = decodePayload(call.arguments['payload'] as String?);
    expect(payload?.title, 'Asr');
    expect(payload?.snoozeMinutes, 10);
    expect(payload?.overLockScreen, isFalse);
  });

  test('a silent alert and a reminder use their own channels; a reminder '
      'has no buttons', () async {
    pretendAndroid(exact: true);
    final silent = alertIn(60, 2);

    await PhoneNotifications().replaceAll([
      (
        id: silent.id,
        at: silent.at,
        title: silent.title,
        body: silent.body,
        kind: AlertKind.silent,
        reminder: false,
      ),
      (
        id: 2026102553,
        at: silent.at,
        title: 'Asr in 15 min',
        body: silent.body,
        kind: AlertKind.sound,
        reminder: true,
      ),
    ], delivery);

    final [silentCall, reminderCall] = scheduled().toList();
    expect(detailsOf(silentCall)['channelId'], 'prayer_silent');
    expect(detailsOf(silentCall)['playSound'], isFalse);
    expect(detailsOf(silentCall)['enableVibration'], isFalse);
    expect(detailsOf(reminderCall)['channelId'], 'prayer_reminders');
    expect(detailsOf(reminderCall)['actions'], isNull);
  });

  test(
    'shows prayer alerts full screen when chosen, but never reminders',
    () async {
      pretendAndroid(exact: true);
      final asr = alertIn(60, 2);

      await PhoneNotifications().replaceAll(
        [
          asr,
          (
            id: 2026102553,
            at: asr.at,
            title: 'Asr in 15 min',
            body: asr.body,
            kind: AlertKind.sound,
            reminder: true,
          ),
        ],
        (snoozeMinutes: 10, fullScreen: true, labels: delivery.labels),
      );

      final [prayerCall, reminderCall] = scheduled().toList();
      expect(detailsOf(prayerCall)['fullScreenIntent'], isTrue);
      expect(
        decodePayload(prayerCall.arguments['payload'] as String?)
            ?.overLockScreen,
        isTrue,
      );
      expect(detailsOf(reminderCall)['fullScreenIntent'], isFalse);
    },
  );

  test('Snooze sets the snoozed alert at its time and id', () async {
    pretendAndroid(exact: true);
    final asr = alertIn(10, 2026102528);

    await PhoneNotifications().schedule(asr, delivery);

    expect(scheduled().single.arguments['id'], 2026102528);
  });

  group('a tapped alert', () {
    final asrPayload = encodePayload((
      kind: AlertKind.sound,
      title: 'Asr',
      body: '14:17 · London',
      snoozeMinutes: 10,
      overLockScreen: true,
      labels: delivery.labels,
    ));

    NotificationResponse tapped(String? payload, {String? actionId}) =>
        NotificationResponse(
          notificationResponseType: actionId == null
              ? NotificationResponseType.selectedNotification
              : NotificationResponseType.selectedNotificationAction,
          id: 2026102503,
          actionId: actionId,
          payload: payload,
        );

    test('Snooze brings it back in its Snooze minutes, under its snooze id, '
        'as it was', () async {
      pretendAndroid(exact: true);

      await PhoneNotifications().snooze(
        tapped(asrPayload, actionId: snoozeAction),
      );

      final call = scheduled().single;
      expect(call.arguments['id'], 2026102528);
      expect(call.arguments['title'], 'Asr');
      expect(detailsOf(call)['fullScreenIntent'], isTrue);
    });

    test('Snooze does nothing for an alert that is not ours', () async {
      pretendAndroid(exact: true);

      await PhoneNotifications().snooze(tapped(null, actionId: snoozeAction));

      expect(scheduled(), isEmpty);
    });

    test('Stop needs nothing from the app (the plugin took it away)', () async {
      pretendAndroid(exact: true);

      await onAlertAction(tapped(asrPayload, actionId: stopAction));

      expect(calls, isEmpty);
    });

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

  test('asks Android for full screen and Do Not Disturb access, and takes '
      'an alert away', () async {
    pretendAndroid(exact: true);
    final phone = PhoneNotifications();

    expect(await phone.askFullScreen(), isTrue);
    expect(await phone.hasDndAccess(), isTrue);
    expect(await phone.askDndAccess(), isTrue);
    await phone.cancel(2026102503);

    expect(calls.last.method, 'cancel');
    expect(calls.last.arguments['id'], 2026102503);
  });

  test('takes away a snoozed alert once its time no longer alerts', () async {
    pretendAndroid(exact: true, pending: [2026102528]); // a snoozed Asr

    await PhoneNotifications().replaceAll([alertIn(60, 2026102602)], delivery);

    expect(
      calls.singleWhere((call) => call.method == 'cancel').arguments['id'],
      2026102528,
    );
  });

  test('a snoozed alert counts as an alarm, so Do Not Disturb at prayer '
      "doesn't silence it", () async {
    pretendAndroid(exact: true);

    await PhoneNotifications().schedule(alertIn(10, 2026102528), delivery);
    await PhoneNotifications().schedule(alertIn(10, 2026102503), delivery);

    final [snoozed, prayer] = scheduled().toList();
    expect(detailsOf(snoozed)['category'], 'alarm');
    expect(detailsOf(prayer)['category'], 'reminder');
  });

  test(
    'a silent alert never wakes the screen, even with full screen on',
    () async {
      pretendAndroid(exact: true);
      final asr = alertIn(60, 2);

      await PhoneNotifications().replaceAll(
        [
          (
            id: asr.id,
            at: asr.at,
            title: asr.title,
            body: asr.body,
            kind: AlertKind.silent,
            reminder: false,
          ),
        ],
        (snoozeMinutes: 10, fullScreen: true, labels: delivery.labels),
      );

      expect(detailsOf(scheduled().single)['fullScreenIntent'], isFalse);
    },
  );
}
