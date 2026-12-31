import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/data/widget_looks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.mesharialsadoun.prayer_times/widgets');
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => calls.add(call));
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('hands the payload to the Android widgets', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    await publishToAndroidWidgets('{"v":1}');

    expect(calls.single.method, 'publish');
    expect(calls.single.arguments, '{"v":1}');
  });

  test('asks Android to draw a widget on a look, and to add it', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return call.method == 'add' ? true : Uint8List.fromList([1, 2]);
        });

    expect(await previewAndroidWidget(HomeWidget.ring, lookGlass), [1, 2]);
    expect(await addAndroidWidget(HomeWidget.mini, lookPrayers), isTrue);

    expect(calls.first.arguments, {
      'widget': 'ring',
      'look': 'glass',
      'width': 170.0,
      'height': 170.0,
    });
    expect(calls.last.arguments, {'widget': 'MiniWidget', 'look': 'prayers'});
  });

  test('a widget that fails to draw or be added is no crash', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async => throw PlatformException(code: 'broken'),
        );

    expect(await previewAndroidWidget(HomeWidget.ring, lookGlass), isNull);
    expect(await addAndroidWidget(HomeWidget.ring, lookGlass), isFalse);
  });

  test('does nothing elsewhere: iOS has no widgets yet', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    await publishToAndroidWidgets('{"v":1}');

    expect(calls, isEmpty);
  });
}
