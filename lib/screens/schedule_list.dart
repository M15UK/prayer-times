import 'package:flutter/material.dart';

import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';

/// Today's times, one row each: a prayer from its start to its end (sunrise
/// and Islamic midnight are single times), with its jama'ah time under it
/// where the source publishes one.
class ScheduleList extends StatelessWidget {
  const ScheduleList({
    super.key,
    required this.day,
    required this.asr,
    required this.ends,
    required this.highlight,
    required this.is24Hour,
    this.hidden = const {},
    this.midnight,
  });

  final DayTimes day;
  final AsrMethod asr;

  /// When each prayer's time ends ("HH:mm"); Isha's is Islamic midnight.
  final Map<Prayer, String> ends;

  /// The next prayer, marked in the list.
  final Prayer? highlight;
  final bool is24Hour;

  /// Prayers the user chose not to show.
  final Set<Prayer> hidden;

  /// Islamic midnight ("HH:mm"), or null to leave its row out.
  final String? midnight;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    String clock(String time) =>
        formatClock(time, is24Hour: is24Hour, text: text);
    return Column(
      children: [
        for (final prayer in Prayer.values)
          if (!hidden.contains(prayer))
            if (day.startOf(prayer, asr) case final start?)
              _ScheduleRow(
                name: prayerName(text, prayer),
                times: switch (ends[prayer]) {
                  final end? => text.timeSpan(clock(start), clock(end)),
                  null => clock(start),
                },
                jamaah: switch (day.jamaah[prayer]) {
                  final time? => text.jamaahAt(clock(time)),
                  null => null,
                },
                highlighted: prayer == highlight,
              ),
        if (midnight case final midnight?)
          _ScheduleRow(name: text.islamicMidnight, times: clock(midnight)),
      ],
    );
  }
}

/// A dot, the name, and its times on the other side, read out as one.
class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.name,
    required this.times,
    this.jamaah,
    this.highlighted = false,
  });

  final String name;
  final String times;
  final String? jamaah;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: highlighted
            ? BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              )
            : null,
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.circle,
                size: 8,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(name, style: theme.textTheme.titleMedium)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(times, style: theme.textTheme.titleMedium),
                if (jamaah case final jamaah?)
                  Text(jamaah, style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
