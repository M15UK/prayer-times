/// When to silence the phone: from a minute after each of the five prayers
/// (so its own alert sounds first) for the chosen minutes. Android switches
/// Do Not Disturb on and off at these times (android/…/dnd), even with the
/// app closed.
library;

import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';

/// From one moment to another.
typedef DndWindow = ({DateTime start, DateTime end});

/// Do Not Disturb waits this long after the prayer, so the alert isn't
/// silenced by the Do Not Disturb meant to follow it.
const _afterTheAlert = Duration(minutes: 1);

/// The windows over the next [alertDays] days, including one the phone is
/// already in.
List<DndWindow> planDnd(
  Timetable timetable,
  DateTime now, {
  required int minutes,
  AsrMethod asr = AsrMethod.standard,
}) {
  final length = Duration(minutes: minutes);
  return [
    for (final prayer in upcomingPrayers(
      timetable,
      now.subtract(length + _afterTheAlert),
      asr: asr,
      days: alertDays,
    ))
      if (prayer.at.add(_afterTheAlert) case final start
          when start.add(length).isAfter(now))
        (start: start, end: start.add(length)),
  ];
}
