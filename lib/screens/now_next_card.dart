import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/prayer_ranges.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';

/// The next prayer: when it starts and, if known, when its time ends.
typedef NextPrayerSpan = ({
  Prayer prayer,
  tz.TZDateTime start,
  tz.TZDateTime? end,
});

/// The card at the top of the Times tab: the prayer whose time it is now
/// (or, when none is, the one that ended last), and the next prayer with a
/// countdown and its start and end.
class NowNextCard extends StatelessWidget {
  const NowNextCard({
    super.key,
    required this.now,
    required this.latest,
    required this.running,
    required this.next,
    required this.is24Hour,
  });

  final DateTime now;

  /// The running prayer and when it ends, or the last one to end.
  final CurrentPrayer? latest;

  /// True if [latest] is still running.
  final bool running;

  final NextPrayerSpan? next;
  final bool is24Hour;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    String clock(tz.TZDateTime moment) =>
        formatClock(clockTimeOf(moment), is24Hour: is24Hour, text: text);
    final rows = [
      if (latest case (:final prayer, :final end))
        _Row(
          label: running ? text.nowLabel : text.endedLabel,
          prayer: prayerName(text, prayer),
          lines: [running ? text.untilTime(clock(end)) : clock(end)],
        ),
      if (next case (:final prayer, :final start, :final end))
        _Row(
          label: text.nextPrayerLabel,
          prayer: prayerName(text, prayer),
          lines: [
            formatCountdown(start.difference(now)),
            end == null
                ? clock(start)
                : text.timeSpan(clock(start), clock(end)),
          ],
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          children: [
            for (final (index, row) in rows.indexed) ...[
              if (index > 0) const Divider(),
              row,
            ],
          ],
        ),
      ),
    );
  }
}

/// A small heading over a prayer's name, with its times on the other side.
/// Screen readers hear the row as one.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.prayer, required this.lines});

  final String label;
  final String prayer;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: textTheme.labelMedium),
                  Text(prayer, style: textTheme.headlineSmall),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(lines.first, style: textTheme.titleLarge),
                for (final line in lines.skip(1))
                  Text(line, style: textTheme.bodyLarge),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
