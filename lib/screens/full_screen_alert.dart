import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prayer_times/data/alert_channel.dart';
import 'package:prayer_times/data/alert_payload.dart';
import 'package:prayer_times/data/phone_notifications.dart';

/// The page a full-screen prayer alert opens, over the lock screen: the
/// prayer, Stop and Snooze, and nothing else. On a locked phone, closing it
/// closes the app too, so the rest of the app is never left open there.
Route<void> fullScreenAlertRoute(
  OpenedAlert alert, {
  required PhoneNotifications notifications,
  Future<bool> Function() isLocked = isPhoneLocked,
  Future<void> Function() closeApp = SystemNavigator.pop,
}) => MaterialPageRoute(
  fullscreenDialog: true,
  builder: (_) => _FullScreenAlert(
    alert: alert,
    notifications: notifications,
    isLocked: isLocked,
    closeApp: closeApp,
  ),
);

class _FullScreenAlert extends StatelessWidget {
  const _FullScreenAlert({
    required this.alert,
    required this.notifications,
    required this.isLocked,
    required this.closeApp,
  });

  final OpenedAlert alert;
  final PhoneNotifications notifications;
  final Future<bool> Function() isLocked;
  final Future<void> Function() closeApp;

  Future<void> _close(BuildContext context) async {
    if (await isLocked()) return closeApp();
    if (context.mounted) Navigator.of(context).pop();
  }

  /// Takes the alert away (stopping its sound), then closes.
  Future<void> _stop(BuildContext context) async {
    await notifications.cancel(alert.id);
    if (context.mounted) await _close(context);
  }

  /// Brings the alert back later, takes this one away, then closes.
  Future<void> _snooze(BuildContext context) async {
    final payload = alert.payload;
    await notifications.schedule(
      snoozedAlert(payload, id: alert.id, now: DateTime.now()),
      (
        snoozeMinutes: payload.snoozeMinutes,
        fullScreen: payload.overLockScreen,
        labels: payload.labels,
      ),
    );
    await notifications.cancel(alert.id);
    if (context.mounted) await _close(context);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final payload = alert.payload;
    // The phone's back button closes it the same way.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(context);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(payload.title, style: textTheme.displayMedium),
                  const SizedBox(height: 8),
                  Text(
                    payload.body,
                    style: textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: () => _stop(context),
                    child: Text(payload.labels.stop),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => _snooze(context),
                    child: Text(payload.labels.snooze),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
