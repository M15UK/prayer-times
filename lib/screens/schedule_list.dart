import 'dart:math' show max;

import 'package:flutter/material.dart';

import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/clock_text.dart';
import 'package:prayer_times/screens/prayer_icons.dart';

/// The icon square, and the gaps between the columns.
const _icon = 24.0;
const _gap = 14.0;
const _rowPadding = 16.0;

/// The prayer name always keeps at least this much room; below it the rows
/// stack (times under the name), as they also do above this text size.
const _minName = 56.0;
const _stackAboveScale = 1.3;

/// One row's content, before it is laid out.
typedef _Row = ({
  Prayer icon,
  String name,
  String start,
  String? end,
  String? jamaah,
  bool highlighted,
  bool passed,
});

/// Today's times, one row each: an icon, the name, the prayer's time (or
/// its start and end as one piece) centred in its own column, and the
/// jama'ah time centred in its own faint column where the source publishes
/// them. The next prayer is tinted and bold.
class ScheduleList extends StatelessWidget {
  const ScheduleList({
    super.key,
    required this.day,
    required this.asr,
    required this.ends,
    required this.highlight,
    required this.is24Hour,
    this.hidden = const {},
    this.passed = const {},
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

  /// Prayers whose time has passed today, printed in a lighter ink.
  final Set<Prayer> passed;

  /// Midnight ("HH:mm"), or null to leave its row out.
  final String? midnight;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    String clock(String time) =>
        formatClock(time, is24Hour: is24Hour, text: text);
    final rows = <_Row>[
      for (final prayer in Prayer.values)
        if (!hidden.contains(prayer))
          if (day.startOf(prayer, asr) case final start?)
            (
              icon: prayer,
              name: prayerName(text, prayer),
              start: clock(start),
              end: switch (ends[prayer]) {
                final end? => clock(end),
                null => null,
              },
              jamaah: switch (day.jamaah[prayer]) {
                final time? => clock(time),
                null => null,
              },
              highlighted: prayer == highlight,
              passed: passed.contains(prayer),
            ),
      if (midnight case final midnight?)
        (
          icon: Prayer.isha, // the moon
          name: text.islamicMidnight,
          start: clock(midnight),
          end: null,
          jamaah: null,
          highlighted: false,
          passed: false,
        ),
    ];
    // Some sources (e.g. the Umm al-Qura Calendar) publish no jama'ah times.
    final hasJamaah = rows.any((row) => row.jamaah != null);
    return LayoutBuilder(
      builder: (context, box) {
        final styles = _stylesOf(context);
        double widest(Iterable<String?> times, TextStyle? style) => [
          0.0,
          for (final time in times.nonNulls)
            _width(context, clockSpan(context, time, style)),
        ].reduce(max);
        final columns = (
          times: widest(rows.map((row) => _timesOf(text, row)), styles.bold),
          jamaah: hasJamaah
              ? max(
                  widest(rows.map((row) => row.jamaah), styles.faint),
                  _width(
                    context,
                    TextSpan(
                      text: text.jamaahHeader.toUpperCase(),
                      style: styles.heading,
                    ),
                  ),
                )
              : 0.0,
        );
        final needed =
            2 * _rowPadding +
            _icon +
            _gap +
            _minName +
            columns.times +
            (hasJamaah ? _gap + columns.jamaah : 0);
        final stacked =
            needed > box.maxWidth ||
            MediaQuery.textScalerOf(context).scale(1) > _stackAboveScale;
        return Column(
          children: [
            if (hasJamaah && !stacked)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _rowPadding),
                child: Row(
                  children: [
                    const Spacer(),
                    SizedBox(
                      width: columns.jamaah,
                      child: ExcludeSemantics(
                        child: Text(
                          text.jamaahHeader.toUpperCase(),
                          style: styles.heading,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            for (final row in rows)
              _ScheduleRow(
                row: row,
                columns: columns,
                jamaahColumn: hasJamaah,
                stacked: stacked,
                styles: styles,
              ),
          ],
        );
      },
    );
  }
}

/// How wide [span] is, drawn as the screen will draw it.
double _width(BuildContext context, InlineSpan span) {
  final painter = TextPainter(
    text: span,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width.ceilToDouble();
  painter.dispose();
  return width;
}

/// The list's text styles, so measuring and drawing always agree.
typedef _StyleSet = ({
  TextStyle? regular,
  TextStyle? bold,
  TextStyle? passed,
  TextStyle? faint,
  TextStyle? heading,
});

_StyleSet _stylesOf(BuildContext context) {
  final theme = Theme.of(context);
  final colours = theme.colorScheme;
  return (
    regular: withWeight(theme.textTheme.titleMedium, FontWeight.w400),
    // Measured bold, so a bold (next prayer) row never needs more room.
    bold: withWeight(theme.textTheme.titleMedium, FontWeight.w600),
    passed: withWeight(
      theme.textTheme.titleMedium,
      FontWeight.w400,
    )?.copyWith(color: colours.onSurfaceVariant),
    // The jama'ah times the same size as the prayers' times, only fainter.
    faint: withWeight(
      theme.textTheme.titleMedium,
      FontWeight.w400,
    )?.copyWith(color: colours.onSurfaceVariant),
    heading: smallCaps(
      context,
      theme.textTheme.labelSmall?.copyWith(color: colours.onSurfaceVariant),
    ),
  );
}

/// A row's times as one piece, "6:00 AM–7:42 AM" (or one time), with the
/// AM and PM small. [label] is that plain text, also read out.
class TimeRange extends StatelessWidget {
  const TimeRange({super.key, required this.label, required this.style});

  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    excludeSemantics: true,
    child: RichText(
      text: clockSpan(context, label, style),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    ),
  );
}

/// [row]'s times as one line: "6:00 AM–7:42 AM", or its one time.
String _timesOf(AppLocalizations text, _Row row) => switch (row.end) {
  final end? => text.timeSpan(row.start, end),
  null => row.start,
};

/// One time's row, read out as one.
class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.row,
    required this.columns,
    required this.jamaahColumn,
    required this.stacked,
    required this.styles,
  });

  final _Row row;
  final ({double times, double jamaah}) columns;
  final bool jamaahColumn;
  final bool stacked;
  final _StyleSet styles;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final colours = Theme.of(context).colorScheme;
    final main = row.highlighted
        ? styles.bold
        : row.passed
        ? styles.passed
        : styles.regular;
    final label = _timesOf(text, row);
    final icon = SizedBox.square(
      dimension: _icon,
      child: Center(
        child: PrayerIcon(
          row.icon,
          size: _icon,
          color: row.highlighted ? colours.primary : colours.onSurfaceVariant,
        ),
      ),
    );
    final jamaah = switch (row.jamaah) {
      // Stacked, there's no column heading, so the time says what it is.
      final time? when stacked => ClockText(
        text.jamaahAt(time),
        style: styles.faint,
      ),
      final time? => Semantics(
        label: text.jamaahAt(time),
        excludeSemantics: true,
        child: Text.rich(
          clockSpan(context, time, styles.faint),
          textAlign: TextAlign.center,
        ),
      ),
      null => null,
    };
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: _rowPadding,
          vertical: 12,
        ),
        decoration: row.highlighted
            ? BoxDecoration(
                color: colours.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
              )
            : null,
        child: stacked
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  icon,
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.name, style: main),
                        Semantics(
                          label: label,
                          excludeSemantics: true,
                          child: ClockText(label, style: main),
                        ),
                        ?jamaah,
                      ],
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  icon,
                  const SizedBox(width: _gap),
                  Expanded(child: Text(row.name, style: main)),
                  // Every row's time centred in one column, as wide as the
                  // widest time, in English and Arabic alike.
                  SizedBox(
                    width: columns.times,
                    child: Center(
                      child: TimeRange(label: label, style: main),
                    ),
                  ),
                  if (jamaahColumn) ...[
                    const SizedBox(width: _gap),
                    SizedBox(width: columns.jamaah, child: jamaah),
                  ],
                ],
              ),
      ),
    );
  }
}
