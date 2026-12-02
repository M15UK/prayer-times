import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The line to the app's own Android code for everyday tasks (MainActivity.kt
/// listens on it).
const _channel = MethodChannel('com.mesharialsadoun.prayer_times/app');

/// Opens Android's share sheet with [text].
// shortcut: Android only; add iOS's share sheet with the iOS polish step.
Future<void> shareText(String text) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  await _channel.invokeMethod<void>('share', text);
}
