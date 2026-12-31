/// Which way the Kaaba is, and how far to turn to face it.
library;

import 'package:adhan_dart/adhan_dart.dart' as adhan;

import 'package:prayer_times/data/place.dart';

/// The Kaaba, in Makkah.
const GeoPoint kaaba = (latitude: 21.4225241, longitude: 39.8261818);

/// Facing the Qibla starts this close to it, in degrees, and lasts until
/// this far from it: a shaky hand must not start it again and again.
const _facingFrom = 3.0;
const _facingUntil = 5.0;

/// The shortest way to the Kaaba from [at], in degrees clockwise from true
/// north.
double qiblaFrom(GeoPoint at) =>
    adhan.Qibla.qibla(adhan.Coordinates(at.latitude, at.longitude));

/// How far to turn to face [target] when facing [from], in degrees: to the
/// right above zero, to the left below it, never more than half way round.
double turnTo(double target, {required double from}) =>
    (target - from + 540) % 360 - 180;

/// Whether someone [turn] degrees from the Qibla is facing it; [already] is
/// whether they were a moment ago.
bool isFacing(double turn, {required bool already}) =>
    turn.abs() <= (already ? _facingUntil : _facingFrom);
