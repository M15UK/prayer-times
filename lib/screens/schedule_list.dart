import 'package:flutter/material.dart';

import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/clock_text.dart';

/// The jama'ah column's width, so its times line up under its heading. It
/// grows with the phone's text size.
double _jamaahWidthFor(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(72);

/// Today's times, one row each: a prayer from its start to its end (sunrise
/// and Islamic midnight are single times), with its jama'ah time in a small,
/// faint column at the end where the source publishes them.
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
    // Some sources (e.g. the Umm al-Qura Calendar) publish no jama'ah times.
    final hasJamaah = day.jamaah.isNotEmpty;
    final faint = smallCaps(
      context,
      Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
    return Column(
      children: [
        if (hasJamaah)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const Spacer(),
                SizedBox(
                  width: _jamaahWidthFor(context),
                  child: ExcludeSemantics(
                    child: Text(
                      text.jamaahHeader.toUpperCase(),
                      style: faint,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ),
              ],
            ),
          ),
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
                  final time? => clock(time),
                  null => null,
                },
                jamaahColumn: hasJamaah,
                highlighted: prayer == highlight,
              ),
        if (midnight case final midnight?)
          _ScheduleRow(
            name: text.midnightWorkedOut,
            times: clock(midnight),
            jamaahColumn: hasJamaah,
          ),
      ],
    );
  }
}

/// A dot, the name, its times, and (in its own column) its jama'ah time,
/// read out as one.
class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.name,
    required this.times,
    this.jamaah,
    this.jamaahColumn = false,
    this.highlighted = false,
  });

  final String name;
  final String times;
  final String? jamaah;

  /// True when the list has a jama'ah column, so every row leaves room.
  final bool jamaahColumn;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: highlighted
            ? BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              )
            : null,
        child: LayoutBuilder(
          builder: (context, row) => Row(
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
              FitAtEnd(
                rowWidth: row.maxWidth,
                child: ClockText(times, style: theme.textTheme.titleMedium),
              ),
              if (jamaahColumn)
                SizedBox(
                  width: _jamaahWidthFor(context),
                  child: switch (jamaah) {
                    final time? => Semantics(
                      label: text.jamaahAt(time),
                      excludeSemantics: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: ClockText(
                          time,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    null => null,
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
