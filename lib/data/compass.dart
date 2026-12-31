/// The only code that talks to the phone's compass and its buzz
/// (compass/Compass.kt and MainActivity.kt answer it).
library;

import 'dart:developer' show log;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:prayer_times/data/place.dart';

const _events = EventChannel('com.mesharialsadoun.prayer_times/compass');
const _app = MethodChannel('com.mesharialsadoun.prayer_times/app');

/// Which way the phone faces, in degrees clockwise from true north, whether
/// the phone says its compass needs calibrating, and whether metal nearby
/// pulls it off north, which the phone does not say.
typedef CompassReading = ({double heading, bool isWeak, bool isDisturbed});

/// The phone's compass, for as long as it is listened to. [at] corrects it
/// from magnetic to true north; it never leaves the phone. An error means
/// there is no compass to read.
// shortcut: Android only; add iOS's compass with the iOS polish step.
Stream<CompassReading> phoneCompass(GeoPoint at) =>
    defaultTargetPlatform == TargetPlatform.android
    ? _events.receiveBroadcastStream([at.latitude, at.longitude]).map(_reading)
    : Stream.error(UnsupportedError('No compass on this platform yet'));

CompassReading _reading(Object? event) => switch (event) {
  [final double heading, final bool isWeak, final bool isDisturbed] => (
    heading: heading,
    isWeak: isWeak,
    isDisturbed: isDisturbed,
  ),
  _ => throw FormatException('Not a compass reading: $event'),
};

/// One short buzz.
Future<void> buzzPhone() async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await _app.invokeMethod<void>('buzz');
  } on PlatformException catch (error, stack) {
    // Nothing is lost: the screen turns green too.
    log('The buzz failed', error: error, stackTrace: stack);
  }
}
