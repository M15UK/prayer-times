import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/alert_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.mesharialsadoun.prayer_times/alerts');
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return call.method == 'isLocked' ? true : null;
        });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('hands Android the Do Not Disturb windows, in milliseconds', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    await replaceDndWindows([
      (
        start: DateTime.utc(2026, 10, 25, 14, 17),
        end: DateTime.utc(2026, 10, 25, 14, 37),
      ),
    ]);

    expect(calls.single.method, 'scheduleDnd');
    expect(jsonDecode(calls.single.arguments as String), [
      {
        'start': DateTime.utc(2026, 10, 25, 14, 17).millisecondsSinceEpoch,
        'end': DateTime.utc(2026, 10, 25, 14, 37).millisecondsSinceEpoch,
      },
    ]);
  });

  test('asks Android whether the phone is locked', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    expect(await isPhoneLocked(), isTrue);
  });

  test('does nothing elsewhere: only Android has these yet', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    await replaceDndWindows(const []);

    expect(await isPhoneLocked(), isFalse);
    expect(calls, isEmpty);
  });
}
