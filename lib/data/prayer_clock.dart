/// Turns a timetable's clock times into real moments, so the app can count
/// down correctly across clock changes and wherever the phone is.
library;

import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/timetable.dart';

/// The prayers the countdown counts to. Sunrise ends Fajr's time but is not
/// a prayer itself.
const countdownPrayers = [
  Prayer.fajr,
  Prayer.dhuhr,
  Prayer.asr,
  Prayer.maghrib,
  Prayer.isha,
];

/// The calendar date ("yyyy-mm-dd") that [moment] falls on in [zone].
String dateIn(tz.Location zone, DateTime moment) =>
    tz.TZDateTime.from(moment, zone).toIso8601String().substring(0, 10);

/// The real moment of [clockTime] ("HH:mm") on [date] in [zone].
/// On 29 March, "13:10" in London is 12:10 UTC because the clocks went
/// forward; the timezone database knows every such change.
tz.TZDateTime momentOf(tz.Location zone, String date, String clockTime) {
  final day = DateTime.parse(date);
  // A Dart 3 list pattern: splits "13:10" into hour 13 and minute 10.
  final [hour, minute] = clockTime.split(':').map(int.parse).toList();
  return tz.TZDateTime(zone, day.year, day.month, day.day, hour, minute);
}

/// "HH:mm" for [moment] on its own zone's clock.
String clockTimeOf(tz.TZDateTime moment) {
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${twoDigits(moment.hour)}:${twoDigits(moment.minute)}';
}

/// The calendar date ("yyyy-mm-dd") after [date].
String nextDate(String date) {
  final day = DateTime.parse(date);
  return DateTime.utc(
    day.year,
    day.month,
    day.day + 1,
  ).toIso8601String().substring(0, 10);
}

/// The calendar date ("yyyy-mm-dd") before [date].
String previousDate(String date) {
  final day = DateTime.parse(date);
  return DateTime.utc(
    day.year,
    day.month,
    day.day - 1,
  ).toIso8601String().substring(0, 10);
}

/// One prayer still to come: its [date] and clock [time] as the timetable
/// shows them, and the real moment [at] which it starts.
typedef UpcomingPrayer = ({
  Prayer prayer,
  String date,
  String time,
  tz.TZDateTime at,
});

/// Every prayer that starts after [now], in order, over [days] calendar days
/// from today in the timetable's own time zone, with Asr chosen by [asr].
/// [prayers] can add sunrise. Days missing from the timetable (a new year
/// not published yet) are skipped.
List<UpcomingPrayer> upcomingPrayers(
  Timetable timetable,
  DateTime now, {
  AsrMethod asr = AsrMethod.standard,
  int days = 2,
  List<Prayer> prayers = countdownPrayers,
}) {
  final zone = tz.getLocation(timetable.timeZone);
  return [
    for (final date in datesFrom(zone, now, days))
      ..._prayersOn(timetable, zone, date, asr, prayers),
  ].where((next) => next.at.isAfter(now)).toList();
}

/// The calendar dates ("yyyy-mm-dd") of [days] days from today in [zone].
/// Built from the calendar date, not by adding 24 hours, which would be
/// wrong on the 23- and 25-hour days when the clocks change.
List<String> datesFrom(tz.Location zone, DateTime now, int days) {
  final today = DateTime.parse(dateIn(zone, now));
  return [
    for (var offset = 0; offset < days; offset++)
      DateTime.utc(
        today.year,
        today.month,
        today.day + offset,
      ).toIso8601String().substring(0, 10),
  ];
}

/// [prayers] on [date], or none if the timetable lacks that day.
Iterable<UpcomingPrayer> _prayersOn(
  Timetable timetable,
  tz.Location zone,
  String date,
  AsrMethod asr,
  List<Prayer> prayers,
) sync* {
  final day = timetable.days[date];
  if (day == null) return;
  for (final prayer in prayers) {
    if (day.startOf(prayer, asr) case final time?) {
      yield (
        prayer: prayer,
        date: date,
        time: time,
        at: momentOf(zone, date, time),
      );
    }
  }
}

/// The first prayer that starts after [now], today or tomorrow.
/// Null if the timetable has no more days (the new year is not published
/// yet).
UpcomingPrayer? nextPrayer(
  Timetable timetable,
  DateTime now, {
  AsrMethod asr = AsrMethod.standard,
}) => upcomingPrayers(timetable, now, asr: asr).firstOrNull;

/// The time whose part of the day it is at [now] on [date]: the latest of
/// the day's times (sunrise included: the morning) that has started, with
/// Asr chosen by [asr]. Null before Fajr, or for a day the timetable lacks.
Prayer? prayerAt(
  Timetable timetable,
  String date,
  DateTime now, {
  AsrMethod asr = AsrMethod.standard,
}) {
  final day = timetable.days[date];
  if (day == null) return null;
  final zone = tz.getLocation(timetable.timeZone);
  return Prayer.values
      .where(
        (prayer) => switch (day.startOf(prayer, asr)) {
          final time? => !momentOf(zone, date, time).isAfter(now),
          null => false,
        },
      )
      .lastOrNull;
}

/// "2:08:05" for 2 hours, 8 minutes and 5 seconds.
String formatCountdown(Duration remaining) {
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  final minutes = twoDigits(remaining.inMinutes.remainder(60));
  final seconds = twoDigits(remaining.inSeconds.remainder(60));
  return '${remaining.inHours}:$minutes:$seconds';
}
