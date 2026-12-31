import 'dart:math' show max, min;

import 'package:flutter/material.dart';

import 'package:prayer_times/data/hijri_month.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/calendar_month.dart'
    show GlassCard, calendarMargin, calendarMaxWidth, dayAndHijri;
import 'package:prayer_times/screens/clock_text.dart';
import 'package:prayer_times/screens/prayer_icons.dart';

const _rowHeight = 38.0;
const _rowPadding = 8.0;

/// How many days show at once: the user found the whole month too long and
/// eight days too short. The half one, fading out, shows there are more to
/// scroll to.
const _daysShown = 10.5;
const _fade = 30.0;

/// How many days before today still show when the timetable opens.
const _daysAbove = 4;

/// The room for a day's two dates; the times share the rest.
const _dates = 86.0;

/// A time's size, or smaller where a column is narrow: every time in the
/// table is the same size. "12:09" is under three times as wide as it is
/// tall in the app's font.
const _timeSize = 15.0;
const _widthOfTime = 2.9;

/// Every day of a Hijri month with its six times, one row each, today's on
/// white: a few at a time on a dark glass card, the rest by scrolling. It
/// opens with today in view.
class MonthTimetable extends StatefulWidget {
  const MonthTimetable({
    super.key,
    required this.bar,
    required this.month,
    required this.today,
    required this.timesOn,
    required this.isLoading,
    required this.asr,
    required this.is24Hour,
  });

  /// The month's name and arrows.
  final Widget bar;
  final HijriMonth month;
  final DateTime today;

  /// A date's times, or null if there are none (or not yet).
  final DayTimes? Function(DateTime date) timesOn;
  final bool Function(DateTime date) isLoading;
  final AsrMethod asr;
  final bool is24Hour;

  @override
  State<MonthTimetable> createState() => _MonthTimetableState();
}

class _MonthTimetableState extends State<MonthTimetable> {
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  /// Scrolled so today is in view, once the list's height is known.
  ScrollController _scrollFor(double height) => _scroll ??= ScrollController(
    initialScrollOffset: switch (widget.month.dayOf(widget.today)) {
      final today? => min(
        max(0, today - 1 - _daysAbove) * _rowHeight,
        max(0, widget.month.length * _rowHeight + _fade - height),
      ),
      null => 0,
    },
  );

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final dates = [
      for (var day = 1; day <= widget.month.length; day++)
        widget.month.date(day),
    ];
    final isEmpty = !dates.any(
      (date) => widget.timesOn(date) != null || widget.isLoading(date),
    );
    return Padding(
      padding: const EdgeInsets.all(calendarMargin),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: calendarMaxWidth),
          child: GlassCard(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                widget.bar,
                const SizedBox(height: 14),
                if (isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      text.noTimesThatMonth,
                      textAlign: TextAlign.center,
                      style: onGlass(
                        context,
                        const TextStyle(fontSize: 16),
                        FontWeight.w400,
                      ),
                    ),
                  )
                else ...[
                  const _PrayerIcons(),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxHeight: _daysShown * _rowHeight,
                      ),
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (box) => LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [max(0, 1 - _fade / box.height), 1],
                          colors: const [Colors.white, Colors.transparent],
                        ).createShader(box),
                        child: _days(text, dates),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// [date]'s times as the screen shows them; empty where there are none.
  List<String> _startsOn(DateTime date, AppLocalizations text) {
    final times = widget.timesOn(date);
    return [
      for (final prayer in Prayer.values)
        switch (times?.startOf(prayer, widget.asr)) {
          final start? => formatClock(
            start,
            is24Hour: widget.is24Hour,
            text: text,
          ),
          null => '',
        },
    ];
  }

  Widget _days(AppLocalizations text, List<DateTime> dates) {
    final starts = [for (final date in dates) _startsOn(date, text)];
    // As long as the longest in each column, so its colons line up when it
    // goes from 9:59 to 10:00.
    final lengths = [
      for (final prayer in Prayer.values)
        starts.map((day) => clockDigits(day[prayer.index]).length).reduce(max),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final column =
            (box.maxWidth - 2 * _rowPadding - _dates) / Prayer.values.length;
        final growth = MediaQuery.textScalerOf(context).scale(1);
        return ListView.builder(
          controller: _scrollFor(box.maxHeight),
          padding: const EdgeInsets.only(bottom: _fade),
          itemExtent: _rowHeight,
          itemCount: dates.length,
          itemBuilder: (context, index) => _DayRow(
            date: dates[index],
            month: widget.month,
            isToday: dates[index] == widget.today,
            starts: starts[index],
            lengths: lengths,
            timeSize: min(_timeSize, column / _widthOfTime / growth),
          ),
        );
      },
    );
  }
}

/// The prayers' icons above their columns; each row says their names.
class _PrayerIcons extends StatelessWidget {
  const _PrayerIcons();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(_rowPadding, 0, _rowPadding, 8),
    child: Row(
      children: [
        const SizedBox(width: _dates),
        for (final prayer in Prayer.values)
          Expanded(
            child: Center(
              child: PrayerIcon(prayer, size: 22, color: Colors.white),
            ),
          ),
      ],
    ),
  );
}

/// One day: its Hijri number and Gregorian date, then its times.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.date,
    required this.month,
    required this.isToday,
    required this.starts,
    required this.lengths,
    required this.timeSize,
  });

  final DateTime date;
  final HijriMonth month;
  final bool isToday;

  /// Each prayer's time as the screen shows it, or empty.
  final List<String> starts;

  /// How many characters the longest time in each column has.
  final List<int> lengths;
  final double timeSize;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final day = month.dayOf(date) ?? 0;
    final occasion = month.occasionOn(day);
    final ink = isToday ? solidGlass : Colors.white;
    return Semantics(
      label: [
        dayAndHijri(text, date, month),
        if (occasion != null) text.occasion(occasion.name),
        for (final (index, prayer) in Prayer.values.indexed)
          if (starts[index].isNotEmpty)
            '${prayerName(text, prayer)} ${starts[index]}',
      ].join(text.listSeparator),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isToday ? Colors.white : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _rowPadding),
          child: Row(
            children: [
              SizedBox(
                width: _dates,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          localDigits('$day', text.localeName),
                          style: onGlass(
                            context,
                            const TextStyle(
                              fontSize: 17,
                              fontFeatures: evenDigits,
                            ),
                            FontWeight.w500,
                            ink: occasion == null || isToday
                                ? ink
                                : goldOnGlass,
                          ),
                        ),
                      ),
                      Text(
                        localDate('d MMM', date, text.localeName),
                        style: onGlass(
                          context,
                          const TextStyle(fontSize: 12.5),
                          FontWeight.w400,
                          ink: ink.withValues(alpha: isToday ? 1 : 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (final (index, start) in starts.indexed)
                Expanded(
                  child: Center(
                    child: _time(context, clockDigits(start), lengths[index]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// [digits], after an unseen digit where the column's others have one more.
  Widget _time(BuildContext context, String digits, int length) => Text.rich(
    TextSpan(
      children: [
        if (digits.isNotEmpty && digits.length < length)
          TextSpan(
            text: digits.characters.first,
            style: const TextStyle(color: Colors.transparent),
          ),
        TextSpan(text: digits),
      ],
    ),
    maxLines: 1,
    style: onGlass(
      context,
      TextStyle(fontSize: timeSize, fontFeatures: evenDigits),
      isToday ? FontWeight.w500 : FontWeight.w400,
      ink: isToday ? solidGlass : Colors.white,
    ),
  );
}
