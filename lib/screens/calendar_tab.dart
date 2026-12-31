import 'dart:async';
import 'dart:developer' show log;

import 'package:flutter/material.dart';

import 'package:prayer_times/data/hijri_month.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/calendar_month.dart';
import 'package:prayer_times/screens/month_timetable.dart';

/// The Calendar tab: a Hijri month with the chosen day's times under it, or,
/// from the button beside the month's name, that month's whole timetable.
class CalendarTab extends StatefulWidget {
  const CalendarTab({
    super.key,
    required this.today,
    required this.timetable,
    required this.loadYear,
    required this.asr,
    required this.is24Hour,
    required this.onSky,
  });

  /// Today's date where the times are for.
  final DateTime today;

  /// The times already loaded: this year's, and in December the next too.
  final Timetable timetable;

  /// Loads another year of the same place's times: a Hijri month often runs
  /// across two years.
  final Future<Timetable> Function(int year) loadYear;

  final AsrMethod asr;
  final bool is24Hour;

  /// True on a painting, which shows through.
  final bool onSky;

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  late HijriMonth _month = HijriMonth.of(widget.today);
  late DateTime _chosen = widget.today;
  var _asTimetable = false;

  /// The days of the other years asked for; null while on their way.
  final _otherYears = <int, Map<String, DayTimes>?>{};

  /// A slower drag than this is not a swipe.
  static const _swipeSpeed = 200;

  /// The dates and times must fit their columns; the Times tab grows as
  /// large as the phone asks.
  static const _largestText = 1.3;

  @override
  void initState() {
    super.initState();
    _loadMissingYears();
  }

  /// Asks for the times of any year this month is in that isn't here yet.
  void _loadMissingYears() {
    for (final year in {_month.date(1).year, _month.date(_month.length).year}) {
      final isHere =
          _otherYears.containsKey(year) ||
          widget.timetable.days.keys.any((date) => date.startsWith('$year-'));
      if (!isHere) unawaited(_load(year));
    }
  }

  Future<void> _load(int year) async {
    _otherYears[year] = null;
    try {
      final loaded = await widget.loadYear(year);
      // Without a published year the app works times out itself; those would
      // jump by minutes from one day to the next, so none are shown.
      final sameSource = loaded.sourceId == widget.timetable.sourceId;
      if (!mounted) return;
      setState(() => _otherYears[year] = sameSource ? loaded.days : const {});
    } catch (error, stack) {
      // Whatever went wrong, the calendar itself still works; the year is
      // asked for again when the month changes.
      log('No times for $year', error: error, stackTrace: stack);
      if (mounted) setState(() => _otherYears.remove(year));
    }
  }

  DayTimes? _timesOn(DateTime date) {
    final key = isoDate(date);
    return widget.timetable.days[key] ?? _otherYears[date.year]?[key];
  }

  bool _isLoading(DateTime date) =>
      _otherYears.containsKey(date.year) && _otherYears[date.year] == null;

  /// Turns to [month], on today or else its first day; null stays here.
  void _turnTo(HijriMonth? month) {
    if (month == null) return;
    setState(() {
      _month = month;
      _chosen = month.dayOf(widget.today) == null
          ? month.date(1)
          : widget.today;
      _loadMissingYears();
    });
  }

  void _swiped(DragEndDetails drag) {
    final speed = drag.primaryVelocity ?? 0;
    if (speed.abs() < _swipeSpeed) return;
    final leftToRight = Directionality.of(context) == TextDirection.ltr;
    _turnTo((speed < 0) == leftToRight ? _month.next : _month.previous);
  }

  @override
  Widget build(BuildContext context) {
    final bar = _MonthBar(
      month: _month,
      asTimetable: _asTimetable,
      onTurn: _turnTo,
      onSwap: () => setState(() => _asTimetable = !_asTimetable),
    );
    final page = _asTimetable
        ? MonthTimetable(
            key: ValueKey(_month),
            bar: bar,
            month: _month,
            today: widget.today,
            timesOn: _timesOn,
            isLoading: _isLoading,
            asr: widget.asr,
            is24Hour: widget.is24Hour,
          )
        : CalendarMonth(
            key: const ValueKey('month'),
            bar: bar,
            month: _month,
            today: widget.today,
            chosen: _chosen,
            onChosen: (date) => setState(() => _chosen = date),
            times: _timesOn(_chosen),
            isLoading: _isLoading(_chosen),
            asr: widget.asr,
            is24Hour: widget.is24Hour,
          );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _largestText,
      child: ColoredBox(
        color: widget.onSky ? Colors.transparent : solidGlass,
        child: GestureDetector(
          onHorizontalDragEnd: _swiped,
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            layoutBuilder: (current, previous) =>
                Stack(fit: StackFit.expand, children: [...previous, ?current]),
            child: page,
          ),
        ),
      ),
    );
  }
}

/// The month's name between the arrows, the Gregorian months it falls in
/// under it, and a list button beside it that swaps the calendar for the
/// timetable. The whole name is the button, so it is easy to press.
class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.month,
    required this.asTimetable,
    required this.onTurn,
    required this.onSwap,
  });

  final HijriMonth month;
  final bool asTimetable;
  final ValueChanged<HijriMonth?> onTurn;
  final VoidCallback onSwap;

  static const _icon = 22.0;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final words = MaterialLocalizations.of(context);
    Widget arrow(IconData icon, String name, HijriMonth? to) => IconButton(
      icon: Icon(icon),
      iconSize: 28,
      color: Colors.white,
      disabledColor: Colors.white.withValues(alpha: 0.3),
      tooltip: name,
      onPressed: to == null ? null : () => onTurn(to),
    );
    return Row(
      children: [
        arrow(Icons.chevron_left, words.previousMonthTooltip, month.previous),
        Expanded(
          child: Tooltip(
            message: asTimetable ? text.monthView : text.monthlyTimetable,
            child: Semantics(
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: onSwap,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // As much room as the icon takes, so the name stands
                        // in the middle.
                        const SizedBox(width: _icon + _gap),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${text.hijriMonth('m${month.month}')} '
                              '${localDigits('${month.year}', text.localeName)}',
                              style: onGlass(
                                context,
                                const TextStyle(fontSize: 26, height: 1.3),
                                FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: _gap),
                        Icon(
                          asTimetable
                              ? Icons.calendar_month_outlined
                              : Icons.format_list_bulleted,
                          size: _icon,
                          color: Colors.white,
                        ),
                      ],
                    ),
                    Text(
                      _gregorian(text),
                      textAlign: TextAlign.center,
                      style: onGlass(
                        context,
                        const TextStyle(fontSize: 14, height: 1.4),
                        FontWeight.w300,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        arrow(Icons.chevron_right, words.nextMonthTooltip, month.next),
      ],
    );
  }

  /// "December 2026 to January 2027", with the year once if it is the same.
  String _gregorian(AppLocalizations text) {
    final first = month.date(1);
    final last = month.date(month.length);
    final locale = text.localeName;
    final end = localDate('MMMM yyyy', last, locale);
    if (first.month == last.month) return end;
    return text.monthsSpanned(
      localDate(first.year == last.year ? 'MMMM' : 'MMMM yyyy', first, locale),
      end,
    );
  }
}
