import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:prayer_times/data/dnd_plan.dart';

/// The line to the app's own Android code for alerts (MainActivity.kt
/// listens on it): Do Not Disturb, and the lock screen.
const _channel = MethodChannel('com.mesharialsadoun.prayer_times/alerts');

/// Hands Android the times to silence the phone (none: stop silencing). It
/// switches Do Not Disturb on and off at them, even with the app closed.
/// iOS doesn't let apps do this.
Future<void> replaceDndWindows(List<DndWindow> windows) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  await _channel.invokeMethod<void>(
    'scheduleDnd',
    jsonEncode([
      for (final (:start, :end) in windows)
        {
          'start': start.millisecondsSinceEpoch,
          'end': end.millisecondsSinceEpoch,
        },
    ]),
  );
}

/// True while the phone is locked, so the full-screen alert closes the app
/// rather than leave it open over the lock screen.
Future<bool> isPhoneLocked() async {
  if (defaultTargetPlatform != TargetPlatform.android) return false;
  return await _channel.invokeMethod<bool>('isLocked') ?? false;
}
