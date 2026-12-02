/// When each prayer's time ends, and which prayer's time it is now, as
/// Sahih Muslim 612 sets them out: Fajr until sunrise, Dhuhr until Asr,
/// Asr until Maghrib, Maghrib until Isha, and Isha until Islamic midnight.
library;

import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';

/// A prayer whose time is running: from its start until its [end].
typedef CurrentPrayer = ({Prayer prayer, tz.TZDateTime end});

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

/// The prayer whose time [now] falls in, or null (e.g. between sunrise and
/// Dhuhr, or after midnight). Yesterday counts too, for last night's Isha.
CurrentPrayer? currentPrayer(
  Timetable timetable,
  DateTime now, {
  AsrMethod asr = AsrMethod.standard,
}) {
  final zone = tz.getLocation(timetable.timeZone);
  final today = dateIn(zone, now);
  for (final date in [previousDate(today), today]) {
    final day = timetable.days[date];
    if (day == null) continue;
    for (final prayer in countdownPrayers) {
      final start = day.startOf(prayer, asr);
      final end = prayerEnd(timetable, date, prayer, asr: asr);
      if (start == null || end == null) continue;
      if (!now.isBefore(momentOf(zone, date, start)) && now.isBefore(end)) {
        return (prayer: prayer, end: end);
      }
    }
  }
  return null;
}

/// The prayer whose time ended most recently before [now], and when: e.g.
/// Fajr (at sunrise) until Dhuhr, or Isha (at midnight) until Fajr. Looks
/// back to yesterday; null if nothing ended in that time.
CurrentPrayer? lastEnded(
  Timetable timetable,
  DateTime now, {
  AsrMethod asr = AsrMethod.standard,
}) {
  final today = dateIn(tz.getLocation(timetable.timeZone), now);
  final ended = [
    for (final date in [previousDate(today), today])
      for (final prayer in countdownPrayers)
        if (prayerEnd(timetable, date, prayer, asr: asr) case final end?
            when !end.isAfter(now))
          (prayer: prayer, end: end),
  ];
  return ended.isEmpty
      ? null
      : ended.reduce((a, b) => b.end.isAfter(a.end) ? b : a);
}
