import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/prayer_ranges.dart';
import 'package:prayer_times/data/source_line.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/extra_times_section.dart';
import 'package:prayer_times/screens/next_prayer_card.dart';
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

    final next = nextPrayer(timetable, now, asr: asr);
    final extras = dayExtras(timetable, today);
    final ends = {
      for (final prayer in Prayer.values)
        if (prayerEnd(timetable, today, prayer, asr: asr) case final end?)
          prayer: clockTimeOf(end),
    };
    final smallText = Theme.of(context).textTheme.bodySmall;
    final current = prayerAt(timetable, today, now, asr: asr);
    // Sky's colour for this part of the day; null in the other styles.
    final field = Theme.of(context).extension<SkyColours>()?.at(current);
    final list = Column(
      children: [
        _PlaceCard(
          place: times.place,
          automatic: automatic,
          timetable: timetable,
          onPressed: onChangePlace,
        ),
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
          passed: {
            if (current != null)
              for (final prayer in Prayer.values)
                if (prayer.index < current.index) prayer,
          },
          midnight: switch (extras?.midnight) {
            final midnight? when !hiddenExtras.contains(ExtraTime.midnight) =>
              clockTimeOf(midnight),
            _ => null,
          },
        ),
      ],
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        // On Sky the countdown runs edge to edge; otherwise it is a card.
        Padding(
          padding: field == null
              ? const EdgeInsets.fromLTRB(16, 16, 16, 0)
              : EdgeInsets.zero,
          child: NextPrayerCard(
            now: now,
            next: switch (next) {
              (:final prayer, :final at, date: _, time: _) => (
                prayer: prayer,
                start: at,
              ),
              null => null,
            },
            field: field,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sky's rows sit on the ground; Warm's share one card. Space,
              // not lines, between the rows either way.
              if (field == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                    child: list,
                  ),
                )
              else
                list,
              // Hanafi chosen, but this source only publishes the standard
              // Asr.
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
          ),
        ),
      ],
    );
  }
}

/// The place, with no box around it, and where its times come from faint
/// underneath (calculated or adjusted times say so); tap to choose another.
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
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      // Screen readers hear "Use my location" for automatic mode.
      leading: Icon(
        icon,
        color: colours.onSurfaceVariant,
        semanticLabel: automatic ? text.useMyLocation : null,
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
    );
  }
}

/// Today's Gregorian and Umm al-Qura Hijri dates on one line, and a button
/// to choose which times show.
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
      padding: const EdgeInsetsDirectional.only(start: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${shortDate(date, text.localeName)}'
              ' · $hijriDate',
              style: textTheme.titleSmall,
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
