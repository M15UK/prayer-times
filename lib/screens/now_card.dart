import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/prayer_ranges.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';

/// "Now: Dhuhr · until 14:17 · 2:08:00 left" while a prayer's time runs;
/// after Islamic midnight, a note that Isha's preferred time is over.
/// Nothing between sunrise and Dhuhr, when no prayer is due.
class NowCard extends StatelessWidget {
  const NowCard({
    super.key,
    required this.current,
    required this.ishaOver,
    required this.now,
    required this.is24Hour,
  });

  final CurrentPrayer? current;
  final bool ishaOver;
  final DateTime now;
  final bool is24Hour;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final Widget? content = switch (current) {
      (:final prayer, :final end) => Column(
        children: [
          Text(
            text.nowPrayer(prayerName(text, prayer)),
            style: textTheme.titleLarge,
          ),
          Text(
            text.nowUntil(
              _endText(text, prayer, end),
              formatCountdown(end.difference(now)),
            ),
            style: textTheme.bodyLarge,
          ),
        ],
      ),
      null when ishaOver => Text(
        text.ishaPreferredOver,
        style: textTheme.bodyLarge,
        textAlign: TextAlign.center,
      ),
      null => null,
    };
    if (content == null) return const SizedBox.shrink();
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(child: content),
      ),
    );
  }

  /// "14:17", or for Isha "22:57 (Islamic midnight)": its end is worked out.
  String _endText(AppLocalizations text, Prayer prayer, tz.TZDateTime end) {
    final time = formatClock(clockTimeOf(end), is24Hour: is24Hour, text: text);
    return prayer == Prayer.isha ? text.atMidnight(time) : time;
  }
}
