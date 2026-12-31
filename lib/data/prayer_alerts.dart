/// Plans the prayer alerts: which prayers, when, and what each one says.
/// Pure Dart, so it can be tested without a phone.
library;

import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/adjusted_timetable.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';

/// The user's choice for prayer alerts. [askFirst] (before the app has asked
/// for permission) counts as on. Saved by name, so never rename these.
enum PrayerAlerts { askFirst, on, off }

/// One alert to show on the phone at [at]: a prayer (or sunrise), or a
/// [reminder] before one.
typedef PrayerAlert = ({
  int id,
  tz.TZDateTime at,
  String title,
  String body,
  AlertKind kind,
  bool reminder,
});

/// How many days ahead to plan. Five prayers a day keeps this at 50 alerts
/// at most, under the 64 that iOS keeps waiting at once.
// shortcut: reminders and sunrise can take Android past 64 waiting alerts;
// plan fewer days on iOS when it is added.
const alertDays = 10;

/// A fixed id for [prayer] on its date, e.g. 2026102503 for Asr on 25
/// October 2026. Fixed ids mean replanning only ever replaces an alert
/// already showing with the same prayer's (e.g. Asr moved to the Hanafi
/// time). The last two digits: 0–5 the times, 25–30 snoozed ones, 50–55
/// reminders.
int alertId(UpcomingPrayer prayer) => _dayId(prayer.date) + prayer.prayer.index;

/// The id of the reminder before [prayer].
int reminderId(UpcomingPrayer prayer) => alertId(prayer) + _reminderOffset;

/// The id an alert gets once snoozed; a snoozed alert keeps its own.
int snoozeIdFor(int id) => isSnoozeId(id) ? id : id + _snoozeOffset;

/// Which time (its [Prayer] index) an alert, reminder or snooze is for.
int prayerSlotOf(int id) => id % _snoozeOffset;

/// True for a snoozed alert, which replanning leaves alone. (Ids from before
/// Step 12 had nine digits: they are never snoozed ones.)
bool isSnoozeId(int id) {
  final slot = id % 100;
  return id >= 1000000000 &&
      slot >= _snoozeOffset &&
      slot < _snoozeOffset + Prayer.values.length;
}

const _snoozeOffset = 25;
const _reminderOffset = 50;

int _dayId(String date) => int.parse(date.replaceAll('-', '')) * 100;

/// The alerts for every time in the next [alertDays] days of [times], each
/// as [kinds] chooses (see [alertKindOf]), plus a reminder the [reminders]
/// minutes before where chosen. Written in [text]'s language. Calculated or
/// adjusted times say so, as on the screen.
List<PrayerAlert> planAlerts({
  required ResolvedTimes times,
  required DateTime now,
  required AsrMethod asr,
  required AppLocalizations text,
  required bool is24Hour,
  Map<Prayer, AlertKind> kinds = const {},
  Map<Prayer, int> reminders = const {},
}) {
  final where = times.place?.nameFor(text.localeName) ?? text.yourLocation;
  final calculated = isCalculated(times.timetable);
  final adjusted = isAdjusted(times.timetable);
  final upcoming = upcomingPrayers(
    times.timetable,
    now,
    asr: asr,
    days: alertDays,
    prayers: Prayer.values,
  );
  return [
    for (final next in upcoming)
      if (alertKindOf(kinds, next.prayer) case final kind
          when kind != AlertKind.off) ...[
        if (reminders[next.prayer] case final minutes?)
          if (next.at.subtract(Duration(minutes: minutes)) case final at
              when at.isAfter(now))
            (
              id: reminderId(next),
              at: at,
              title: text.reminderTitle(prayerName(text, next.prayer), minutes),
              body: _body(next, where, calculated, adjusted, is24Hour, text),
              kind: kind,
              reminder: true,
            ),
        (
          id: alertId(next),
          at: next.at,
          title: prayerName(text, next.prayer),
          body: _body(next, where, calculated, adjusted, is24Hour, text),
          kind: kind,
          reminder: false,
        ),
      ],
  ]..sort((a, b) => a.at.compareTo(b.at));
}

/// "14:17 · London", saying so if the times are calculated or adjusted.
String _body(
  UpcomingPrayer prayer,
  String where,
  bool calculated,
  bool adjusted,
  bool is24Hour,
  AppLocalizations text,
) => [
  formatClock(prayer.time, is24Hour: is24Hour, text: text),
  where,
  if (calculated) text.calculated,
  if (adjusted) text.adjustedMark,
].join(' · ');
