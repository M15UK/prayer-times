import 'package:flutter/material.dart';

import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/clock_text.dart';

/// Each time's icon, after the sun's place in the sky, so the list can be
/// read at a glance.
const prayerIcons = {
  Prayer.fajr: Icons.nights_stay_outlined,
  Prayer.sunrise: Icons.wb_sunny_outlined,
  Prayer.dhuhr: Icons.light_mode_outlined,
  Prayer.asr: Icons.brightness_5_outlined,
  Prayer.maghrib: Icons.wb_twilight,
  Prayer.isha: Icons.bedtime_outlined,
};
const midnightIcon = Icons.dark_mode_outlined;

/// The icon's size, and with the gap after it, the room it takes in a row.
const _iconSize = 22.0;
const _iconAndGap = 38.0;

/// Above this text size the rows stack (times under the name) rather than
/// shrink, so large text stays large.
const _stackAboveScale = 1.3;

/// The jama'ah column's width, so its times line up under its heading. It
/// grows with the phone's text size.
double _jamaahWidthFor(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(72);

/// Today's times, one row each: an icon, the name, the prayer from its start
/// to its end (sunrise and midnight are single times), and its jama'ah time
/// in a small, faint column where the source publishes them. The next prayer
/// is tinted and bold. No lines between rows: space separates them.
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

  /// When each prayer's time ends ("HH:mm"); Isha's is midnight.
  final Map<Prayer, String> ends;

  /// The next prayer, marked in the list.
  final Prayer? highlight;
  final bool is24Hour;

  /// Prayers the user chose not to show.
  final Set<Prayer> hidden;

  /// Midnight ("HH:mm"), or null to leave its row out.
  final String? midnight;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    String clock(String time) =>
        formatClock(time, is24Hour: is24Hour, text: text);
    // Some sources (e.g. the Umm al-Qura Calendar) publish no jama'ah times.
    final hasJamaah = day.jamaah.isNotEmpty;
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) > _stackAboveScale;
    return Column(
      children: [
        if (hasJamaah && !stacked)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Spacer(),
                SizedBox(
                  width: _jamaahWidthFor(context),
                  child: ExcludeSemantics(
                    child: Text(
                      text.jamaahHeader.toUpperCase(),
                      style: smallCaps(
                        context,
                        theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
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
                icon: prayerIcons[prayer]!,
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
                stacked: stacked,
                highlighted: prayer == highlight,
              ),
        if (midnight case final midnight?)
          _ScheduleRow(
            icon: midnightIcon,
            name: text.islamicMidnight,
            times: clock(midnight),
            jamaahColumn: hasJamaah,
            stacked: stacked,
          ),
      ],
    );
  }
}

/// One time's row, read out as one.
class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.icon,
    required this.name,
    required this.times,
    required this.jamaahColumn,
    required this.stacked,
    this.jamaah,
    this.highlighted = false,
  });

  final IconData icon;
  final String name;
  final String times;
  final String? jamaah;

  /// True when the list has a jama'ah column, so every row leaves room.
  final bool jamaahColumn;

  /// True at large text sizes: the times go under the name.
  final bool stacked;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    final colours = theme.colorScheme;
    final main = withWeight(
      theme.textTheme.titleMedium,
      highlighted ? FontWeight.w600 : FontWeight.w400,
    );
    final faint = theme.textTheme.bodySmall?.copyWith(
      color: colours.onSurfaceVariant,
    );
    final jamaahCell = switch (jamaah) {
      // Stacked, there's no column heading, so the time says what it is.
      final time? when stacked => ClockText(text.jamaahAt(time), style: faint),
      final time? => Semantics(
        label: text.jamaahAt(time),
        excludeSemantics: true,
        child: ClockText(time, style: faint),
      ),
      null => null,
    };
    final glyph = ExcludeSemantics(
      child: Icon(
        icon,
        size: _iconSize,
        color: highlighted ? colours.primary : colours.onSurfaceVariant,
      ),
    );
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: highlighted
            ? BoxDecoration(
                color: colours.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
              )
            : null,
        child: stacked
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  glyph,
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: main),
                        ClockText(times, style: main),
                        ?jamaahCell,
                      ],
                    ),
                  ),
                ],
              )
            : LayoutBuilder(
                builder: (context, row) => Row(
                  children: [
                    glyph,
                    const SizedBox(width: _iconAndGap - _iconSize),
                    Expanded(child: Text(name, style: main)),
                    FitAtEnd(
                      // The room left after the icon and the jama'ah column.
                      rowWidth:
                          row.maxWidth -
                          _iconAndGap -
                          (jamaahColumn ? _jamaahWidthFor(context) : 0),
                      share: 0.7,
                      child: ClockText(times, style: main),
                    ),
                    if (jamaahColumn)
                      SizedBox(
                        width: _jamaahWidthFor(context),
                        child: switch (jamaahCell) {
                          final cell? => FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: cell,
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
