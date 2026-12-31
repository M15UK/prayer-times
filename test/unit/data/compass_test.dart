import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/compass.dart';
import 'package:prayer_times/data/place.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const events = EventChannel('com.mesharialsadoun.prayer_times/compass');
  const app = MethodChannel('com.mesharialsadoun.prayer_times/app');

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger
      ..setMockStreamHandler(events, null)
      ..setMockMethodCallHandler(app, null);
  });

  test('tells Android where it is, and reads where the phone faces', () async {
    Object? sent;
    messenger.setMockStreamHandler(
      events,
      MockStreamHandler.inline(
        onListen: (arguments, sink) {
          sent = arguments;
          sink
            ..success([84.5, false, false])
            ..success([85.0, true, false])
            ..success([85.5, false, true])
            ..endOfStream();
        },
      ),
    );

    final readings = await phoneCompass(london.point).toList();

    expect(sent, [london.latitude, london.longitude]);
    expect(readings, [
      (heading: 84.5, isWeak: false, isDisturbed: false),
      (heading: 85.0, isWeak: true, isDisturbed: false),
      (heading: 85.5, isWeak: false, isDisturbed: true),
    ]);
  });

  test('passes on that the phone has no compass', () async {
    messenger.setMockStreamHandler(
      events,
      MockStreamHandler.inline(
        onListen: (_, sink) => sink.error(code: 'no_compass'),
      ),
    );

    await expectLater(
      phoneCompass(london.point),
      emitsError(isA<PlatformException>()),
    );
  });

  test('says so where the app cannot read a compass yet', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    await expectLater(
      phoneCompass(london.point),
      emitsError(isUnsupportedError),
    );
  });

  test('buzzes on Android, and a buzz that fails is not an error', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(app, (call) async {
      calls.add(call.method);
      throw PlatformException(code: 'broken');
    });

    await buzzPhone();

    expect(calls, ['buzz']);
  });
}
