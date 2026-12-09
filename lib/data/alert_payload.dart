/// What a prayer alert carries with it, so its Snooze button can bring it
/// back even when the app is closed, and the full-screen page knows what to
/// show.
library;

import 'dart:convert';

import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/prayer_alerts.dart';

/// The words on the alerts and on Android's notification settings page, in
/// the app's language.
typedef AlertLabels = ({
  String stop,
  String snooze,
  String soundChannel,
  String silentChannel,
  String reminderChannel,
});

/// How the alerts are delivered: the Snooze length, whether prayer alerts
/// may show over the lock screen, and their words.
typedef AlertDelivery = ({
  int snoozeMinutes,
  bool fullScreen,
  AlertLabels labels,
});

/// One alert's [AlertDelivery] and words, stored in its notification.
typedef AlertPayload = ({
  AlertKind kind,
  String title,
  String body,

  /// The prayer's time, and the place line under it, shown apart.
  String time,
  String detail,
  int snoozeMinutes,

  /// True if the alert may open its page over the lock screen.
  bool overLockScreen,
  AlertLabels labels,
});

String encodePayload(AlertPayload payload) => jsonEncode({
  'kind': payload.kind.name,
  'title': payload.title,
  'body': payload.body,
  'time': payload.time,
  'detail': payload.detail,
  'snoozeMinutes': payload.snoozeMinutes,
  'overLockScreen': payload.overLockScreen,
  'labels': {
    'stop': payload.labels.stop,
    'snooze': payload.labels.snooze,
    'soundChannel': payload.labels.soundChannel,
    'silentChannel': payload.labels.silentChannel,
    'reminderChannel': payload.labels.reminderChannel,
  },
});

/// The payload in a notification, or null if there is none or it isn't
/// ours (e.g. from an older version).
AlertPayload? decodePayload(String? saved) {
  if (saved == null) return null;
  final Object? json;
  try {
    json = jsonDecode(saved);
  } on FormatException {
    return null;
  }
  if (json case {
    'kind': final String kind,
    'title': final String title,
    'body': final String body,
    'time': final String time,
    'detail': final String detail,
    'snoozeMinutes': final int snoozeMinutes,
    'overLockScreen': final bool overLockScreen,
    'labels': {
      'stop': final String stop,
      'snooze': final String snooze,
      'soundChannel': final String soundChannel,
      'silentChannel': final String silentChannel,
      'reminderChannel': final String reminderChannel,
    },
  }) {
    final alertKind = AlertKind.values.asNameMap()[kind];
    if (alertKind == null) return null;
    return (
      kind: alertKind,
      title: title,
      body: body,
      time: time,
      detail: detail,
      snoozeMinutes: snoozeMinutes,
      overLockScreen: overLockScreen,
      labels: (
        stop: stop,
        snooze: snooze,
        soundChannel: soundChannel,
        silentChannel: silentChannel,
        reminderChannel: reminderChannel,
      ),
    );
  }
  return null;
}

/// The alert [id] (from [payload]) brought back [AlertPayload.snoozeMinutes]
/// after [now], under its snooze id.
PrayerAlert snoozedAlert(
  AlertPayload payload, {
  required int id,
  required DateTime now,
}) => (
  id: snoozeIdFor(id),
  at: tz.TZDateTime.from(
    now,
    tz.UTC,
  ).add(Duration(minutes: payload.snoozeMinutes)),
  title: payload.title,
  body: payload.body,
  time: payload.time,
  detail: payload.detail,
  kind: payload.kind,
  reminder: false,
);
