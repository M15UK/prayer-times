/// Times worked out from a day's prayer times: Imsak, the end of Suhoor,
/// the times voluntary prayer is forbidden, Islamic midnight and the last
/// third of the night. No source publishes them, so the app always shows
/// them as worked out. The minutes are scholars' estimates, chosen by the
/// user in Step 11 (see the sources there).
library;

import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';

/// The extra times, each of which can be hidden on the Display page. Never
/// rename one: hidden ones are saved by name.
enum ExtraTime { imsak, suhoorEnd, forbidden, midnight, lastThird }

/// Imsak is a precaution only: the fast itself starts at Fajr.
const imsakMinutesBeforeFajr = 10;

/// Until the sun is "a spear's length" up (scholars say 12–20 minutes).
const forbiddenAfterSunrise = 15;

/// While the sun is at its height (scholars say about 5–10 minutes).
const forbiddenBeforeDhuhr = 5;

/// While the sun turns pale and sets (scholars say 15–25 minutes).
const forbiddenBeforeMaghrib = 20;

/// From one moment to another.
typedef TimeSpan = ({tz.TZDateTime from, tz.TZDateTime to});

/// The night after a day's Maghrib: Islamic midnight, halfway from Maghrib
/// to the next Fajr (rounded down, so Isha never seems to last longer), and
/// the start of its last third (rounded up).
typedef IslamicNight = ({tz.TZDateTime midnight, tz.TZDateTime lastThird});

/// A day's extra times. The night ones are null when the timetable has no
/// next day to measure the night to (e.g. on 31 December).
typedef DayExtras = ({
  tz.TZDateTime imsak,
  tz.TZDateTime suhoorEnd,
  ({TimeSpan afterSunrise, TimeSpan beforeDhuhr, TimeSpan beforeMaghrib})
  forbidden,
  tz.TZDateTime? midnight,
  tz.TZDateTime? lastThird,
});

/// [date]'s extra times, or null if the timetable lacks that day.
DayExtras? dayExtras(Timetable timetable, String date) {
  final zone = tz.getLocation(timetable.timeZone);
  final start = timetable.days[date]?.start;
  if (start == null) return null;
  // Every day has all six start times: checked when a timetable is read.
  tz.TZDateTime at(Prayer prayer) => momentOf(zone, date, start[prayer]!);
  final fajr = at(Prayer.fajr);
  final sunrise = at(Prayer.sunrise);
  final dhuhr = at(Prayer.dhuhr);
  final maghrib = at(Prayer.maghrib);
  final night = nightAfter(timetable, date);
  return (
    imsak: fajr.subtract(const Duration(minutes: imsakMinutesBeforeFajr)),
    suhoorEnd: fajr,
    forbidden: (
      afterSunrise: (
        from: sunrise,
        to: sunrise.add(const Duration(minutes: forbiddenAfterSunrise)),
      ),
      beforeDhuhr: (
        from: dhuhr.subtract(const Duration(minutes: forbiddenBeforeDhuhr)),
        to: dhuhr,
      ),
      beforeMaghrib: (
        from: maghrib.subtract(const Duration(minutes: forbiddenBeforeMaghrib)),
        to: maghrib,
      ),
    ),
    midnight: night?.midnight,
    lastThird: night?.lastThird,
  );
}

/// The night from [date]'s Maghrib to the next day's Fajr, measured in real
/// time, so a night across a clock change is split correctly. Null if
/// either day is missing.
IslamicNight? nightAfter(Timetable timetable, String date) {
  final zone = tz.getLocation(timetable.timeZone);
  final tomorrow = nextDate(date);
  final maghrib = timetable.days[date]?.start[Prayer.maghrib];
  final fajr = timetable.days[tomorrow]?.start[Prayer.fajr];
  if (maghrib == null || fajr == null) return null;
  final from = momentOf(zone, date, maghrib);
  final length = momentOf(zone, tomorrow, fajr).difference(from);
  return (
    midnight: _wholeMinute(from.add(length ~/ 2), roundUp: false),
    lastThird: _wholeMinute(from.add(length * 2 ~/ 3), roundUp: true),
  );
}

tz.TZDateTime _wholeMinute(tz.TZDateTime moment, {required bool roundUp}) {
  const minute = Duration.millisecondsPerMinute;
  final extra = moment.millisecondsSinceEpoch % minute;
  if (extra == 0) return moment;
  final down = moment.millisecondsSinceEpoch - extra;
  return tz.TZDateTime.fromMillisecondsSinceEpoch(
    moment.location,
    roundUp ? down + minute : down,
  );
}
