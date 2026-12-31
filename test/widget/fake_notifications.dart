import 'package:flutter/services.dart';

import 'package:prayer_times/data/alert_payload.dart';
import 'package:prayer_times/data/phone_notifications.dart';
import 'package:prayer_times/data/prayer_alerts.dart';

/// A pretend phone for screen tests: answers permission questions as told
/// and records what the app asks for and which alerts it hands over.
class FakeNotifications implements PhoneNotifications {
  FakeNotifications({
    this.allowed = true,
    this.exact = true,
    this.exactAfterSwitch = true,
    this.fails = false,
    this.dndAccess = false,
    this.dndAfterAsking = true,
    this.fullScreenAllowed = true,
  });

  /// Whether Do Not Disturb access is allowed now, and after asking.
  bool dndAccess;
  final bool dndAfterAsking;

  /// Whether the user allows full-screen alerts when asked.
  final bool fullScreenAllowed;

  /// Every delivery handed over with a list of alerts.
  final deliveries = <AlertDelivery>[];

  /// Alerts set one at a time (e.g. snoozed), and ids taken away.
  final scheduled = <PrayerAlert>[];
  final cancelled = <int>[];

  /// Whether the user allows notifications when asked.
  final bool allowed;

  /// Whether asking fails, as the plugin does if a request is already open.
  final bool fails;

  /// Whether exact alarms are allowed now, and after the switch is opened.
  bool exact;
  final bool exactAfterSwitch;

  /// What the app asked the phone for, in order.
  final asked = <String>[];

  /// Every list of alerts handed to the phone, oldest first.
  final replaced = <List<PrayerAlert>>[];

  @override
  Future<void> start({void Function(OpenedAlert alert)? onOpen}) async {}

  @override
  Future<OpenedAlert?> openedFrom() async => null;

  @override
  Future<bool> askToNotify() async {
    if (fails) throw PlatformException(code: 'permissionRequestInProgress');
    asked.add('notify');
    return allowed;
  }

  @override
  Future<bool> canBeExact() async => exact;

  @override
  Future<bool> openExactSwitch() async {
    asked.add('exact switch');
    return exact = exactAfterSwitch;
  }

  @override
  Future<bool> askFullScreen() async {
    asked.add('full screen');
    return fullScreenAllowed;
  }

  @override
  Future<bool> hasDndAccess() async => dndAccess;

  @override
  Future<bool> askDndAccess() async {
    asked.add('dnd access');
    return dndAccess = dndAfterAsking;
  }

  @override
  Future<void> replaceAll(
    List<PrayerAlert> alerts,
    AlertDelivery delivery,
  ) async {
    replaced.add(alerts);
    deliveries.add(delivery);
  }

  @override
  Future<void> schedule(PrayerAlert alert, AlertDelivery delivery) async =>
      scheduled.add(alert);

  /// Whether taking an alert away fails, as a platform call can.
  bool cancelFails = false;

  @override
  Future<void> cancel(int id) async {
    if (cancelFails) throw PlatformException(code: 'cancel_failed');
    cancelled.add(id);
  }
}
