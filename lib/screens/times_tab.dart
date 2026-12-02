import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/prayer_ranges.dart';
import 'package:prayer_times/data/source_line.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/extra_times_section.dart';
import 'package:prayer_times/screens/now_next_card.dart';
import 'package:prayer_times/screens/schedule_list.dart';

/// The Times tab: the prayer now and the next one, the place and where its
/// times come from, then today's times from start to end.
class TimesTab extends StatelessWidget {
  const TimesTab({
    super.key,
    required this.times,
    required this.automatic,
    required this.now,
    required this.asr,
    required this.is24Hour,
    required this.hidden,
    required this.hiddenExtras,
    required this.onRetry,
    required this.onChangePlace,
    required this.onChooseTimes,
  });

  final ResolvedTimes times;
  final bool automatic;
  final DateTime now;
  final AsrMethod asr;
  final bool is24Hour;
  final Set<Prayer> hidden;
  final Set<ExtraTime> hiddenExtras;
  final VoidCallback onRetry;
  final VoidCallback onChangePlace;

  /// Opens the choice of times shown.
  final VoidCallback onChooseTimes;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final timetable = times.timetable;
    final today = dateIn(tz.getLocation(timetable.timeZone), now);
    final day = timetable.days[today];
    if (day == null) {
      return TimesNotice(
        message: text.loadFailed,
        action: text.retry,
        onPressed: onRetry,
      );
    }

    final current = currentPrayer(timetable, now, asr: asr);
    final next = nextPrayer(timetable, now, asr: asr);
    final extras = dayExtras(timetable, today);
    final ends = {
      for (final prayer in Prayer.values)
        if (prayerEnd(timetable, today, prayer, asr: asr) case final end?)
          prayer: clockTimeOf(end),
    };
    final smallText = Theme.of(context).textTheme.bodySmall;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        NowNextCard(
          now: now,
          latest: current ?? lastEnded(timetable, now, asr: asr),
          running: current != null,
          next: switch (next) {
            (:final prayer, :final date, :final at, time: _) => (
              prayer: prayer,
              start: at,
              end: prayerEnd(timetable, date, prayer, asr: asr),
            ),
            null => null,
          },
          is24Hour: is24Hour,
        ),
        const SizedBox(height: 16),
        _PlaceCard(
          place: times.place,
          automatic: automatic,
          timetable: timetable,
          onPressed: onChangePlace,
        ),
        const SizedBox(height: 16),
        _ScheduleHeading(
          date: DateTime.parse(today),
          onChooseTimes: onChooseTimes,
        ),
        ScheduleList(
          day: day,
          asr: asr,
          ends: ends,
          // After Isha the next prayer is tomorrow's Fajr: mark nothing.
          highlight: next?.date == today ? next?.prayer : null,
          is24Hour: is24Hour,
          hidden: hidden,
          midnight: switch (extras?.midnight) {
            final midnight? when !hiddenExtras.contains(ExtraTime.midnight) =>
              clockTimeOf(midnight),
            _ => null,
          },
        ),
        // Hanafi chosen, but this source only publishes the standard Asr.
        if (asr == AsrMethod.hanafi && day.asrHanafi == null)
          Text(text.hanafiNotPublished, style: smallText),
        if (extras != null) ...[
          const SizedBox(height: 16),
          ExtraTimesSection(
            extras: extras,
            // Midnight is in the list above.
            hidden: {...hiddenExtras, ExtraTime.midnight},
            is24Hour: is24Hour,
          ),
        ],
      ],
    );
  }
}

/// The place, with where its times come from underneath (calculated or
/// adjusted times say so); tap to choose another place.
class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.place,
    required this.automatic,
    required this.timetable,
    required this.onPressed,
  });

  /// Null when the times are calculated for the user's own position.
  final Place? place;
  final bool automatic;
  final Timetable timetable;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final colours = Theme.of(context).colorScheme;
    final icon = automatic
        ? Icons.my_location
        : (place?.isMosque ?? false)
        ? Icons.mosque
        : Icons.place_outlined;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: colours.secondaryContainer,
          // Screen readers hear "Use my location" for automatic mode.
          child: Icon(
            icon,
            semanticLabel: automatic ? text.useMyLocation : null,
          ),
        ),
        title: Text(place?.nameFor(text.localeName) ?? text.yourLocation),
        // The exact credit London and KACST agreed to, kept whole but quiet.
        subtitle: Text(
          sourceLine(timetable, text),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: colours.onSurfaceVariant),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onPressed,
      ),
    );
  }
}

/// Today's Gregorian and Umm al-Qura Hijri dates on one line, a button that
/// explains the times (which are worked out, and the jama'ah column), and a
/// button to choose which times show.
class _ScheduleHeading extends StatelessWidget {
  const _ScheduleHeading({required this.date, required this.onChooseTimes});

  final DateTime date;
  final VoidCallback onChooseTimes;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    // Only the numbers come from the library; month names are our own,
    // checked in English and Arabic.
    // Day and month only, so both dates fit on one line.
    final hijri = HijriCalendar.fromDate(date);
    final hijriDate = '${hijri.hDay} ${text.hijriMonth('m${hijri.hMonth}')}';
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${DateFormat('EEE d MMM', text.localeName).format(date)}'
              ' · $hijriDate',
              style: textTheme.titleSmall,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: text.aboutTheseTimes,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(text.aboutTheseTimes),
                content: Text(text.timesInfo),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      MaterialLocalizations.of(context).okButtonLabel,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: text.timesShown,
            onPressed: onChooseTimes,
          ),
        ],
      ),
    );
  }
}

/// A message instead of times, with a way forward (or two).
class TimesNotice extends StatelessWidget {
  const TimesNotice({
    super.key,
    required this.message,
    required this.action,
    required this.onPressed,
    this.otherAction,
    this.onOther,
  });

  final String message;
  final String action;
  final VoidCallback onPressed;

  /// An optional second, quieter way forward.
  final String? otherAction;
  final VoidCallback? onOther;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onPressed, child: Text(action)),
            if (otherAction case final other?)
              TextButton(onPressed: onOther, child: Text(other)),
          ],
        ),
      ),
    );
  }
}
