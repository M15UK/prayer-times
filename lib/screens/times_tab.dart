import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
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
    this.countdownKey,
    this.timesKey,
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

  /// Mark the countdown and the first words under it (the place), so the
  /// painting behind can be fitted between them.
  final Key? countdownKey;
  final Key? timesKey;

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
    final smallText = Theme.of(context).textTheme.bodySmall;
    final current = prayerAt(timetable, today, now, asr: asr);
    // Sky's colour for this part of the day; null in the other styles.
    final sky = Theme.of(context).extension<SkyColours>();
    final field = sky?.at(current);
    // The style's painting, all day; null for Plain sky and the others.
    final picture = sky?.painting;
    final list = Column(
      children: [
        _PlaceCard(
          key: timesKey,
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
          // When each prayer starts only, as the user chose: no end times.
          ends: const {},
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
    final view = ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        // Edge to edge in every style, under the tabs' band.
        NextPrayerCard(
          now: now,
          next: switch (next) {
            (:final prayer, :final at, date: _, time: _) => (
              prayer: prayer,
              start: at,
            ),
            null => null,
          },
          field: field,
          onPicture: picture != null,
          countdownKey: countdownKey,
        ),
        Padding(
          // On Sky's painting the list sits a little lower, so the town
          // shows between the countdown and the times.
          padding: EdgeInsets.fromLTRB(16, picture == null ? 8 : 96, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The same in every style, straight on the page: only the
              // background and the countdown above change. Space, not lines,
              // between the rows.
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
    if (picture == null) return view;
    // On the painting's dark hillside, the words are light, as in dark mode.
    final dark = appTheme(AppColour.sky, Brightness.dark, null);
    return Theme(
      data: MediaQuery.boldTextOf(context) ? withBoldText(dark) : dark,
      child: view,
    );
  }
}

/// The place, with no box around it, and where its times come from faint
/// underneath (calculated or adjusted times say so); tap to choose another.
class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    super.key,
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
    final hijriDate = localDigits(
      '${hijri.hDay} ${text.hijriMonth('m${hijri.hMonth}')}',
      text.localeName,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${shortDate(date, text.localeName)}'
              '${text.pairSeparator}$hijriDate',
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
