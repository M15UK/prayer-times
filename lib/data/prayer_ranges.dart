/// When each prayer's time ends, as Sahih Muslim 612 sets them out: Fajr
/// until sunrise, Dhuhr until Asr, Asr until Maghrib, Maghrib until Isha,
/// and Isha until midnight.
library;

import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';

/// When [prayer]'s time ends on [date], with Asr chosen by [asr]. Null for
/// sunrise (not a prayer), a missing day, or Isha on a day with no next day
/// to find midnight from.
tz.TZDateTime? prayerEnd(
  Timetable timetable,
  String date,
  Prayer prayer, {
  AsrMethod asr = AsrMethod.standard,
}) {
  final day = timetable.days[date];
  if (day == null) return null;
  final zone = tz.getLocation(timetable.timeZone);
  tz.TZDateTime? startOf(Prayer next) => switch (day.startOf(next, asr)) {
    final time? => momentOf(zone, date, time),
    null => null,
  };
  return switch (prayer) {
    Prayer.fajr => startOf(Prayer.sunrise),
    Prayer.sunrise => null,
    Prayer.dhuhr => startOf(Prayer.asr),
    Prayer.asr => startOf(Prayer.maghrib),
    Prayer.maghrib => startOf(Prayer.isha),
    Prayer.isha => _ishaMidnight(timetable, date),
  };
}

/// Islamic midnight after [date]'s Isha. Null with no next day to find it
/// from, or on a far-north summer night so short that midnight would come
/// before Isha even starts.
tz.TZDateTime? _ishaMidnight(Timetable timetable, String date) {
  final midnight = nightAfter(timetable, date)?.midnight;
  final isha = timetable.days[date]?.start[Prayer.isha];
  if (midnight == null || isha == null) return null;
  final zone = tz.getLocation(timetable.timeZone);
  return midnight.isAfter(momentOf(zone, date, isha)) ? midnight : null;
}
