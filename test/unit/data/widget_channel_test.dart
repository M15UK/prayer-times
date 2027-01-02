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

  void answer(Object? Function(MethodCall call) reply) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return reply(call);
          });

  test('asks Android to draw a widget as set up, and to add it', () async {
    answer((call) => call.method == 'add' ? true : Uint8List.fromList([1, 2]));
    final ring = HomeWidget.ring.setup.withLook(lookGlass);

    expect(await previewAndroidWidget(HomeWidget.ring, ring), [1, 2]);
    expect(
      await addAndroidWidget(HomeWidget.mini, HomeWidget.mini.setup),
      isTrue,
    );

    expect(calls.first.arguments, {
      'widget': 'ring',
      'setup': '{"look":"glass","parts":["timer","time"],"size":100}',
    });
    expect((calls.last.arguments as Map)['widget'], 'MiniWidget');
  });

  test('lists the widgets on the home screen, each as it is set up', () async {
    answer(
      (_) => [
        {'id': 7, 'widget': 'glass', 'setup': '{"look":"liquid40"}'},
        {'id': 8, 'widget': 'day', 'setup': '{}'},
        {'id': 9, 'widget': 'fromALaterVersion', 'setup': '{}'},
      ],
    );

    final placed = await placedAndroidWidgets();

    expect(placed.map((copy) => (copy.id, copy.widget)), [
      (7, HomeWidget.glass),
      (8, HomeWidget.day),
    ]);
    expect(placed.first.setup, HomeWidget.glass.setup.withLook('liquid40'));
    expect(placed.last.setup, HomeWidget.day.setup);
  });

  test('saves one copy of a widget by its number', () async {
    await saveAndroidWidget(7, const WidgetSetup(lookWhite, {WidgetPart.date}));

    expect(calls.single.method, 'save');
    expect(calls.single.arguments, {
      'id': 7,
      'setup': '{"look":"white","parts":["date"],"size":100}',
    });
  });

  test(
    'a widget that fails to draw, be added or be saved is no crash',
    () async {
      answer((_) => throw PlatformException(code: 'broken'));
      final setup = HomeWidget.ring.setup;

      expect(await previewAndroidWidget(HomeWidget.ring, setup), isNull);
      expect(await addAndroidWidget(HomeWidget.ring, setup), isFalse);
      expect(await placedAndroidWidgets(), isEmpty);
      await saveAndroidWidget(7, setup);
    },
  );

  test('does nothing elsewhere: iOS has no widgets yet', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    await publishToAndroidWidgets('{"v":1}');

    expect(calls, isEmpty);
  });
}
