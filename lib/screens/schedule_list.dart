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

/// The space between a time's digits and its AM or PM.
const _markerGap = 4.0;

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

/// A time's parts: "11:57 PM" is 11, 57 and PM; "17:53" has no marker.
typedef ClockParts = ({String hours, String minutes, String marker});

/// How wide each part of a time is drawn: as wide as the widest of today's
/// times, so every time in a column lines up on its colon.
typedef ClockSlots = ({
  double hours,
  double colon,
  double minutes,
  double marker,
});

/// One time: hours, a colon, two minute digits (Western or Arabic), then
/// perhaps AM or PM. A start and end ("5:04 AM–6:39 AM") is not one.
final _clock = RegExp(r'^([0-9٠-٩]{1,2}):([0-9٠-٩]{2})(?: (\S+))?$');

/// [time]'s parts, or null for anything that isn't one time.
ClockParts? _partsOf(String time) => switch (_clock.firstMatch(time)) {
  final match? => (
    hours: match.group(1) ?? '',
    minutes: match.group(2) ?? '',
    marker: match.group(3) ?? '',
  ),
  null => null,
};

/// Today's times, one row each: an icon, the name, the prayer's time in its
/// own column, and the jama'ah time in another where the source publishes
/// them. Every time is the same size and weight, and lines up on its colon
/// with the others in its column. The next prayer is tinted, its name bold.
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
        final time = DefaultTextStyle.of(context).style.merge(styles.time);
        double widest(Iterable<String> pieces, TextStyle style) => [
          0.0,
          for (final piece in pieces)
            _width(context, TextSpan(text: piece, style: style)),
        ].reduce(max);
        final parts = [
          for (final row in rows) ...[
            if (row.end == null) ?_partsOf(row.start),
            if (row.jamaah case final jamaah?) ?_partsOf(jamaah),
          ],
        ];
        final slots = (
          hours: widest(parts.map((part) => part.hours), time),
          colon: widest([':'], time),
          minutes: widest(parts.map((part) => part.minutes), time),
          marker: widest(
            parts.map((part) => part.marker),
            time.merge(clockMarkerStyle(time)),
          ),
        );
        final oneTime =
            slots.hours +
            slots.colon +
            slots.minutes +
            (slots.marker > 0 ? _markerGap + slots.marker : 0);
        final ranges = [
          0.0,
          for (final row in rows)
            if (row.end != null)
              _width(context, clockSpan(context, _timesOf(text, row), time)),
        ].reduce(max);
        final columns = (
          times: max(oneTime, ranges),
          jamaah: hasJamaah
              ? max(
                  oneTime,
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
                slots: slots,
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
  TextStyle? time,
  TextStyle? timePassed,
  TextStyle? heading,
});

_StyleSet _stylesOf(BuildContext context) {
  final theme = Theme.of(context);
  final colours = theme.colorScheme;
  // Every time, the prayers' and the jama'ah alike, in one size and weight;
  // only a passed prayer's are lighter in colour.
  final time = withWeight(
    theme.textTheme.titleMedium,
    FontWeight.w500,
  )?.copyWith(fontFeatures: evenDigits);
  return (
    regular: withWeight(theme.textTheme.titleMedium, FontWeight.w400),
    bold: withWeight(theme.textTheme.titleMedium, FontWeight.w600),
    passed: withWeight(
      theme.textTheme.titleMedium,
      FontWeight.w400,
    )?.copyWith(color: colours.onSurfaceVariant),
    time: time?.copyWith(color: colours.onSurface),
    timePassed: time?.copyWith(color: colours.onSurfaceVariant),
    heading: smallCaps(
      context,
      theme.textTheme.labelSmall?.copyWith(color: colours.onSurfaceVariant),
    ),
  );
}

/// A row's times as one piece, "6:00 AM–7:42 AM", with the AM and PM small.
/// [label] is that plain text, also read out.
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

/// One time, lined up with the others in its column: the hours end, the
/// colon sits and the minutes start at the same place in every row, and with
/// [evenDigits] every digit sits under the one above, with AM or PM close
/// beside them. [label] is the whole time, also read out.
class AlignedTime extends StatelessWidget {
  const AlignedTime({
    super.key,
    required this.label,
    required this.parts,
    required this.slots,
    required this.style,
  });

  final String label;
  final ClockParts parts;
  final ClockSlots slots;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final faint = base.merge(clockMarkerStyle(base));
    // Pieces side by side, against one [side] of their room.
    Widget slot(double width, Alignment side, List<Widget> pieces) => SizedBox(
      width: width,
      child: Align(alignment: side, child: _besides(pieces)),
    );
    Widget piece(String text, [TextStyle? look]) =>
        Text(text, style: look ?? base, maxLines: 1, softWrap: false);
    // In Arabic, ص and م stand before the hours, and close to them: they
    // move in when the hour has one digit. AM and PM stand after the minutes,
    // which always have two.
    final before = Directionality.of(context) == TextDirection.rtl;
    final hasMarker = slots.marker > 0;
    final markerRoom = hasMarker ? _markerGap + slots.marker : 0.0;
    const gap = SizedBox(width: _markerGap);
    return Semantics(
      label: label,
      excludeSemantics: true,
      // The clock reads left to right in Arabic too: hours, colon, minutes.
      child: _besides([
        slot(slots.hours + (before ? markerRoom : 0), Alignment.centerRight, [
          if (before && hasMarker) ...[piece(parts.marker, faint), gap],
          piece(parts.hours),
        ]),
        slot(slots.colon, Alignment.center, [piece(':')]),
        slot(slots.minutes + (before ? 0 : markerRoom), Alignment.centerLeft, [
          piece(parts.minutes),
          if (!before && hasMarker) ...[gap, piece(parts.marker, faint)],
        ]),
      ]),
    );
  }
}

/// [pieces] in a row from left to right, on one line of writing.
Widget _besides(List<Widget> pieces) => Row(
  mainAxisSize: MainAxisSize.min,
  textDirection: TextDirection.ltr,
  crossAxisAlignment: CrossAxisAlignment.baseline,
  textBaseline: TextBaseline.alphabetic,
  children: pieces,
);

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
    required this.slots,
    required this.jamaahColumn,
    required this.stacked,
    required this.styles,
  });

  final _Row row;
  final ({double times, double jamaah}) columns;
  final ClockSlots slots;
  final bool jamaahColumn;
  final bool stacked;
  final _StyleSet styles;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final colours = Theme.of(context).colorScheme;
    final name = row.highlighted
        ? styles.bold
        : row.passed
        ? styles.passed
        : styles.regular;
    final time = row.passed ? styles.timePassed : styles.time;
    final label = _timesOf(text, row);
    // One time lined up with the others, or a start and end as one piece.
    Widget lined(String label) => switch (_partsOf(label)) {
      final parts? => AlignedTime(
        label: label,
        parts: parts,
        slots: slots,
        style: time,
      ),
      null => TimeRange(label: label, style: time),
    };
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
      final at? when stacked => ClockText(text.jamaahAt(at), style: time),
      final at? => Semantics(
        label: text.jamaahAt(at),
        excludeSemantics: true,
        child: Center(child: lined(at)),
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
                        Text(row.name, style: name),
                        Semantics(
                          label: label,
                          excludeSemantics: true,
                          child: ClockText(label, style: time),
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
                  Expanded(child: Text(row.name, style: name)),
                  // Every time in one column, lined up on its colon, in
                  // English and Arabic alike.
                  SizedBox(
                    width: columns.times,
                    child: Center(child: lined(label)),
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
