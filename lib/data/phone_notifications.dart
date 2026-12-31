import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:prayer_times/data/alert_payload.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/prayer_alerts.dart';

/// The ids of the two buttons on a prayer alert.
const stopAction = 'stop';
const snoozeAction = 'snooze';

/// An alert the user opened, with what it carries.
typedef OpenedAlert = ({int id, AlertPayload payload});

/// The phone's own notifications. The only part of the app that talks to
/// the notifications plugin, so screen tests can use a pretend phone.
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
      // The buttons don't open the app, so only onAlertAction hears them.
      onDidReceiveNotificationResponse: (response) {
        if (_overLockScreen(response) case final opened?) onOpen?.call(opened);
      },
      onDidReceiveBackgroundNotificationResponse: onAlertAction,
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
    // Checked before cancelling, so a failed check can't leave no alerts.
    final mode = await _scheduleMode();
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
    for (final alert in alerts) {
      // The plugin refuses a moment that has passed while planning.
      if (!alert.at.isAfter(DateTime.now())) continue;
      await _schedule(alert, delivery, mode);
    }
  }

  /// Sets one alert, e.g. a snoozed one.
  Future<void> schedule(PrayerAlert alert, AlertDelivery delivery) async =>
      _schedule(alert, delivery, await _scheduleMode());

  /// Takes an alert away, stopping its sound.
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  /// Brings back the alert in [response] after its Snooze length.
  Future<void> snooze(NotificationResponse response) async {
    final payload = decodePayload(response.payload);
    final id = response.id;
    if (payload == null || id == null) return;
    await schedule(snoozedAlert(payload, id: id, now: DateTime.now()), (
      snoozeMinutes: payload.snoozeMinutes,
      fullScreen: payload.overLockScreen,
      labels: payload.labels,
    ));
  }

  Future<AndroidScheduleMode> _scheduleMode() async => await canBeExact()
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  Future<void> _schedule(
    PrayerAlert alert,
    AlertDelivery delivery,
    AndroidScheduleMode mode,
  ) {
    // A silent alert never wakes the screen.
    final fullScreen =
        delivery.fullScreen && !alert.reminder && alert.kind == AlertKind.sound;
    return _plugin.zonedSchedule(
      id: alert.id,
      scheduledDate: alert.at,
      notificationDetails: _detailsFor(alert, delivery.labels, fullScreen),
      androidScheduleMode: mode,
      title: alert.title,
      body: alert.body,
      payload: encodePayload((
        kind: alert.kind,
        title: alert.title,
        body: alert.body,
        snoozeMinutes: delivery.snoozeMinutes,
        overLockScreen: fullScreen,
        labels: delivery.labels,
      )),
    );
  }
}

/// Each kind of alert has its own Android channel: a channel's sound can't
/// change once made. The names show in Android's settings, translated.
NotificationDetails _detailsFor(
  PrayerAlert alert,
  AlertLabels labels,
  bool fullScreen,
) {
  final silent = alert.kind == AlertKind.silent;
  final (channel, name) = switch ((silent, alert.reminder)) {
    (true, _) => ('prayer_silent', labels.silentChannel),
    (false, true) => ('prayer_reminders', labels.reminderChannel),
    (false, false) => ('prayer_alerts', labels.soundChannel),
  };
  return NotificationDetails(
    android: AndroidNotificationDetails(
      channel,
      name,
      // Reminders don't pop up over what the user is doing.
      importance: alert.reminder
          ? Importance.defaultImportance
          : Importance.high,
      priority: alert.reminder ? Priority.defaultPriority : Priority.high,
      playSound: !silent,
      enableVibration: !silent,
      // On the lock screen as the phone's own privacy setting allows: the
      // place shows only if the user lets notifications show their content.
      visibility: NotificationVisibility.private,
      // A snoozed alert counts as an alarm, which Do Not Disturb at prayer
      // (priority only) lets through.
      category: isSnoozeId(alert.id)
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      styleInformation: BigTextStyleInformation(alert.body),
      fullScreenIntent: fullScreen,
      actions: alert.reminder
          ? null
          : [
              // Stop takes the alert away, which stops its sound.
              AndroidNotificationAction(stopAction, labels.stop),
              AndroidNotificationAction(snoozeAction, labels.snooze),
            ],
    ),
    iOS: DarwinNotificationDetails(presentSound: !silent),
  );
}

/// A button tapped while the app is in the background or closed: Snooze
/// brings the alert back; Stop needs nothing more (the plugin has already
/// taken the alert away).
@pragma('vm:entry-point')
Future<void> onAlertAction(NotificationResponse response) async {
  if (response.actionId != snoozeAction) return;
  // The snoozed alert is set in UTC, so no time zone data is needed here.
  final phone = PhoneNotifications();
  await phone.start();
  await phone.snooze(response);
}
