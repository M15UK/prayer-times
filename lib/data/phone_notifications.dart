import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:prayer_times/data/alert_channel.dart';
import 'package:prayer_times/data/alert_payload.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/prayer_alerts.dart';

/// An alert the user opened, with what it carries.
typedef OpenedAlert = ({int id, AlertPayload payload});

/// The phone's own notifications. The only part of the app that talks to
/// the notifications plugin and the app's Android alert code, so screen
/// tests can use a pretend phone.
///
/// On Android the app's own code shows the alerts (alerts/AlertScheduler.kt),
/// in its own layout, with Stop and Snooze working with the app closed. The
/// plugin still asks for the permissions, and still tells the app which
/// alert opened it. Elsewhere the plugin shows them.
class PhoneNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  /// Gets the plugin ready. It asks for nothing yet: the app asks once it
  /// has times to alert about. [onOpen] hears of a prayer alert opened over
  /// the lock screen while the app runs.
  Future<void> start({void Function(OpenedAlert alert)? onOpen}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        // shortcut: the app icon may show as a white square in the status
        // bar; add a proper small icon with the polish step.
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (_overLockScreen(response) case final opened?) onOpen?.call(opened);
      },
    );
  }

  /// The prayer alert that started the app over the lock screen, if any.
  Future<OpenedAlert?> openedFrom() async {
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final response = launch?.notificationResponse;
    if (launch?.didNotificationLaunchApp != true || response == null) {
      return null;
    }
    return _overLockScreen(response);
  }

  OpenedAlert? _overLockScreen(NotificationResponse response) {
    final payload = decodePayload(response.payload);
    final id = response.id;
    if (payload == null || id == null || !payload.overLockScreen) return null;
    return (id: id, payload: payload);
  }

  /// Asks the user to allow notifications. True if they are allowed.
  Future<bool> askToNotify() async {
    final asking =
        _android?.requestNotificationsPermission() ??
        _ios?.requestPermissions(alert: true, sound: true);
    return await asking ?? false;
  }

  /// Whether alerts can come at the exact minute. Only Android limits this.
  Future<bool> canBeExact() async =>
      await _android?.canScheduleExactNotifications() ?? true;

  /// Opens Android's "Alarms and reminders" switch for this app. True if
  /// exact timing is allowed when the user comes back.
  Future<bool> openExactSwitch() async =>
      await _android?.requestExactAlarmsPermission() ?? true;

  /// Opens Android's full-screen switch for this app (needed from Android
  /// 14). True if full-screen alerts are allowed when the user comes back.
  Future<bool> askFullScreen() async =>
      await _android?.requestFullScreenIntentPermission() ?? false;

  /// Whether the app may switch Do Not Disturb on and off.
  Future<bool> hasDndAccess() async =>
      await _android?.hasNotificationPolicyAccess() ?? false;

  /// Opens Android's Do Not Disturb access page. True if access is allowed
  /// when the user comes back.
  Future<bool> askDndAccess() async =>
      await _android?.requestNotificationPolicyAccess() ?? false;

  /// Swaps every waiting alert for [alerts]. Alerts already showing stay,
  /// and so do snoozed ones while their time still alerts.
  Future<void> replaceAll(
    List<PrayerAlert> alerts,
    AlertDelivery delivery,
  ) async {
    final now = DateTime.now();
    final toCome = [
      for (final alert in alerts)
        if (alert.at.isAfter(now)) alert,
    ];
    if (_android != null) {
      // Alerts the plugin set in older versions would come twice.
      for (final waiting in await _plugin.pendingNotificationRequests()) {
        await _plugin.cancel(id: waiting.id);
      }
      return replaceAlerts([
        for (final alert in toCome) _handOver(alert, delivery),
      ]);
    }
    final stillAlerting = {
      for (final alert in alerts)
        if (!alert.reminder) prayerSlotOf(alert.id),
    };
    for (final waiting in await _plugin.pendingNotificationRequests()) {
      final keep =
          isSnoozeId(waiting.id) &&
          stillAlerting.contains(prayerSlotOf(waiting.id));
      if (!keep) await _plugin.cancel(id: waiting.id);
    }
    for (final alert in toCome) {
      await _schedule(alert, delivery);
    }
  }

  /// Sets one alert, e.g. a snoozed one.
  Future<void> schedule(PrayerAlert alert, AlertDelivery delivery) =>
      _android != null
      ? scheduleAlert(_handOver(alert, delivery))
      : _schedule(alert, delivery);

  /// Takes an alert away, stopping its sound.
  Future<void> cancel(int id) =>
      _android != null ? cancelAlert(id) : _plugin.cancel(id: id);

  Future<void> _schedule(PrayerAlert alert, AlertDelivery delivery) =>
      _plugin.zonedSchedule(
        id: alert.id,
        scheduledDate: alert.at,
        notificationDetails: NotificationDetails(
          iOS: DarwinNotificationDetails(
            presentSound: alert.kind != AlertKind.silent,
          ),
        ),
        // Android sets its alerts itself; this is never used there.
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        title: alert.title,
        body: alert.body,
        payload: _payload(alert, delivery),
      );
}

/// [alert] as the app's Android code keeps it: its id, its moment in
/// milliseconds since 1970 (UTC), and everything it shows.
Map<String, Object> _handOver(PrayerAlert alert, AlertDelivery delivery) => {
  'id': alert.id,
  'at': alert.at.millisecondsSinceEpoch,
  'payload': _payload(alert, delivery),
};

String _payload(PrayerAlert alert, AlertDelivery delivery) => encodePayload((
  kind: alert.kind,
  title: alert.title,
  body: alert.body,
  time: alert.time,
  detail: alert.detail,
  snoozeMinutes: delivery.snoozeMinutes,
  // A silent alert or a reminder never wakes the screen.
  overLockScreen:
      delivery.fullScreen && !alert.reminder && alert.kind == AlertKind.sound,
  labels: delivery.labels,
));
