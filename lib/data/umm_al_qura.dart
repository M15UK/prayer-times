/// Umm al-Qura's prayer times for anywhere in Saudi Arabia, worked out the
/// way ummulqura.org.sa does. Its rules were found by comparing with every
/// official time of 2026 and 2027, in all 173 cities (docs/sources.md): 99%
/// are the same minute and the rest one minute away.
library;

import 'dart:math';

import 'package:adhan_dart/adhan_dart.dart' show Coordinates;
// The library keeps the sun to itself. If an update moves it, this no longer
// builds, and the tests compare it with the official times.
// ignore: implementation_imports
import 'package:adhan_dart/src/SolarCoordinates.dart';
// ignore: implementation_imports
import 'package:adhan_dart/src/SolarTime.dart';

const _fajrAngle = 18.5;

/// Fajr and Asr use the sun as it stands at the end of the day in Riyadh
/// (21:00 UTC), the others as it stands at the time itself.
const _endOfDay = 21 / 24;

/// One day's times, in UTC, before they are rounded to the minute.
typedef UmmAlQuraDay = ({
  DateTime fajr,
  DateTime sunrise,
  DateTime dhuhr,
  DateTime asr,
  DateTime asrHanafi,
  DateTime maghrib,
});

/// The times of [date] at [at].
UmmAlQuraDay ummAlQuraDay(DateTime date, Coordinates at) {
  final midnight = DateTime.utc(date.year, date.month, date.day);
  final sunDay = _repeatsTheDayBefore(midnight)
      ? midnight.subtract(const Duration(days: 1))
      : midnight;
  final sun = SolarTime(sunDay, at);
  final declination = SolarCoordinates(_julianDay(sunDay) + _endOfDay)
      .declination!;

  // The official times turn to the next minute about half a second sooner
  // than ours, and sunrise a second and a half.
  DateTime time(double hours, {double early = 0.5}) => midnight.add(
    Duration(microseconds: ((hours * 3600 + early) * 1e6).round()),
  );
  double untilNoon(double height) =>
      _hoursFromNoon(height, at.latitude, declination);
  double asr(int shadow) =>
      sun.transit +
      untilNoon(_heightAtAsr(shadow, (at.latitude - declination).abs()));
  return (
    fajr: time(sun.transit - untilNoon(-_fajrAngle)),
    sunrise: time(sun.sunrise, early: 1.5),
    dhuhr: time(sun.transit),
    asr: time(asr(1)),
    asrHanafi: time(asr(2)),
    maghrib: time(sun.sunset),
  );
}

/// The official table gives a day or two of each lunar month, around the
/// 4th, the times of the day before. Counted from 1 January 2026, this cycle
/// finds all 38 of them in 2026 and 2027, and no other day.
bool _repeatsTheDayBefore(DateTime day) {
  final since = day.difference(DateTime.utc(2026)).inDays;
  return (since - 21.17) % 29.433 < 1.52;
}

double _julianDay(DateTime day) =>
    day.millisecondsSinceEpoch / Duration.millisecondsPerDay + 2440587.5;

/// How long before or after noon the sun stands at [height] degrees.
double _hoursFromNoon(double height, double latitude, double declination) {
  final (h, l, d) = (_rad(height), _rad(latitude), _rad(declination));
  return acos((sin(h) - sin(l) * sin(d)) / (cos(l) * cos(d))) * 12 / pi;
}

/// The sun's height when a shadow has grown by [shadow] times its object's
/// height since noon, when the sun stood [fromOverhead] degrees from the top.
double _heightAtAsr(int shadow, double fromOverhead) =>
    atan(1 / (shadow + tan(_rad(fromOverhead)))) * 180 / pi;

double _rad(double degrees) => degrees * pi / 180;
