import 'package:flutter/material.dart';

import 'package:prayer_times/data/hijri_month.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/clock_text.dart';
import 'package:prayer_times/screens/prayer_icons.dart';

/// The space round the tab's glass cards and between them, and the widest
/// they grow, on a tablet.
const calendarMargin = 14.0;
const calendarMaxWidth = 480.0;

const _daysInWeek = 7;

/// A Hijri month on one dark glass card, and the chosen day's times on
/// another below it.
class CalendarMonth extends StatelessWidget {
  const CalendarMonth({
    super.key,
    required this.bar,
    required this.month,
    required this.today,
    required this.chosen,
    required this.onChosen,
    required this.times,
    required this.isLoading,
    required this.asr,
    required this.is24Hour,
  });

  /// The month's name and arrows.
  final Widget bar;
  final HijriMonth month;
  final DateTime today;
  final DateTime chosen;
  final ValueChanged<DateTime> onChosen;

  /// The chosen day's times, or null if there are none (or not yet).
  final DayTimes? times;
  final bool isLoading;
  final AsrMethod asr;
  final bool is24Hour;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(calendarMargin),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: calendarMaxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassCard(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
              child: Column(
                children: [
                  bar,
                  const SizedBox(height: 14),
                  const _WeekdayNames(),
                  const SizedBox(height: 4),
                  ..._weeks(),
                ],
              ),
            ),
            const SizedBox(height: calendarMargin),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 16),
              child: _ChosenDay(
                date: chosen,
                month: month,
                times: times,
                isLoading: isLoading,
                asr: asr,
                is24Hour: is24Hour,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Iterable<Widget> _weeks() sync* {
    // How many squares are empty before the 1st, in a week from Sunday.
    final before = month.date(1).weekday % _daysInWeek;
    for (var start = 1 - before; start <= month.length; start += _daysInWeek) {
      yield Row(
        children: [
          for (var day = start; day < start + _daysInWeek; day++)
            Expanded(
              child: day < 1 || day > month.length
                  ? const SizedBox.shrink()
                  : _Day(
                      day: day,
                      month: month,
                      isToday: month.date(day) == today,
                      isChosen: month.date(day) == chosen,
                      onTap: () => onChosen(month.date(day)),
                    ),
            ),
        ],
      );
    }
  }
}

/// A little darker than the app's other glass: these cards reach down to the
/// brightest part of a sunset, and hold small words.
const _calendarGlass = Color(0x8A101A33);

/// One of the tab's dark glass cards.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: _calendarGlass,
    borderRadius: BorderRadius.circular(28),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

/// Sunday to Saturday, short.
class _WeekdayNames extends StatelessWidget {
  const _WeekdayNames();

  @override
  Widget build(BuildContext context) {
    final locale = AppLocalizations.of(context).localeName;
    final isArabic = locale.startsWith('ar');
    return ExcludeSemantics(
      // Each day says its own weekday.
      child: Row(
        children: [
          for (final name in weekdayNames(locale))
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  style: onGlass(
                    context,
                    TextStyle(fontSize: isArabic ? 13 : 12, height: 1.4),
                    FontWeight.w400,
                    ink: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One day: its Hijri number, the Gregorian one small under it. Today is a
/// white circle, the chosen day a ring, and a marked day's number is gold.
class _Day extends StatelessWidget {
  const _Day({
    required this.day,
    required this.month,
    required this.isToday,
    required this.isChosen,
    required this.onTap,
  });

  final int day;
  final HijriMonth month;
  final bool isToday;
  final bool isChosen;
  final VoidCallback onTap;

  static const _height = 52.0;
  static const _circle = 48.0;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final locale = text.localeName;
    final date = month.date(day);
    final occasion = month.occasionOn(day);
    final ink = isToday
        ? solidGlass
        : occasion == null
        ? Colors.white
        : goldOnGlass;
    return Semantics(
      button: true,
      selected: isChosen,
      label: [
        dayAndHijri(text, date, month),
        if (occasion != null) text.occasion(occasion.name),
      ].join(text.listSeparator),
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: _height / 2,
        child: SizedBox(
          height: _height,
          child: Center(
            child: Container(
              width: _circle,
              height: _circle,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isToday ? Colors.white : null,
                border: isChosen && !isToday
                    ? Border.all(color: Colors.white, width: 1.5)
                    : null,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      localDigits('$day', locale),
                      style: onGlass(
                        context,
                        const TextStyle(fontSize: 19, height: 1.15),
                        FontWeight.w500,
                        ink: ink,
                      ),
                    ),
                    Text(
                      localDigits('${date.day}', locale),
                      style: onGlass(
                        context,
                        const TextStyle(fontSize: 12, height: 1.1),
                        FontWeight.w400,
                        ink: isToday
                            ? solidGlass
                            : Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Thursday 31 December 2026, 22 Rajab", for screen readers.
String dayAndHijri(AppLocalizations text, DateTime date, HijriMonth month) =>
    '${localDate('EEEE d MMMM yyyy', date, text.localeName)}'
    '${text.listSeparator}${_hijriDay(text, date, month)}';

String _hijriDay(AppLocalizations text, DateTime date, HijriMonth month) =>
    '${localDigits('${month.dayOf(date)}', text.localeName)} '
    '${text.hijriMonth('m${month.month}')}';

/// The chosen day's name, what it is marked for, and its six times.
class _ChosenDay extends StatelessWidget {
  const _ChosenDay({
    required this.date,
    required this.month,
    required this.times,
    required this.isLoading,
    required this.asr,
    required this.is24Hour,
  });

  final DateTime date;
  final HijriMonth month;
  final DayTimes? times;
  final bool isLoading;
  final AsrMethod asr;
  final bool is24Hour;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final occasion = month.occasionOn(month.dayOf(date) ?? 0);
    const heading = TextStyle(fontSize: 16, height: 1.4);
    return Column(
      children: [
        Text(
          '${localDate('EEEE', date, text.localeName)}'
          '${text.listSeparator}${_hijriDay(text, date, month)}',
          textAlign: TextAlign.center,
          style: onGlass(context, heading, FontWeight.w400),
        ),
        if (occasion != null)
          Text(
            text.occasion(occasion.name),
            textAlign: TextAlign.center,
            style: onGlass(context, heading, FontWeight.w500, ink: goldOnGlass),
          ),
        const SizedBox(height: 12),
        if (times == null && !isLoading)
          Text(
            text.noTimesThatDay,
            textAlign: TextAlign.center,
            style: onGlass(context, heading, FontWeight.w300),
          )
        else
          Row(
            children: [
              for (final prayer in Prayer.values)
                Expanded(child: _time(context, text, prayer)),
            ],
          ),
      ],
    );
  }

  /// One prayer: icon, name and time (blank while it loads).
  Widget _time(BuildContext context, AppLocalizations text, Prayer prayer) {
    final isArabic = text.localeName.startsWith('ar');
    final start = switch (times?.startOf(prayer, asr)) {
      final start? => formatClock(start, is24Hour: is24Hour, text: text),
      null => '',
    };
    return MergeSemantics(
      child: Column(
        children: [
          PrayerIcon(prayer, color: Colors.white.withValues(alpha: 0.9)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              prayerName(text, prayer),
              style: onGlass(
                context,
                TextStyle(fontSize: isArabic ? 13.5 : 12, height: 1.4),
                FontWeight.w400,
                ink: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              clockDigits(start),
              semanticsLabel: start,
              style: onGlass(
                context,
                const TextStyle(
                  fontSize: 17,
                  height: 1.3,
                  fontFeatures: evenDigits,
                ),
                FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
