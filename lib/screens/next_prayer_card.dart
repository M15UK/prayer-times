import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/clock_text.dart';

/// The next prayer and when it starts.
typedef NextPrayerStart = ({Prayer prayer, tz.TZDateTime start});

/// The card at the top of the Times tab: only the next prayer and the time
/// left until it, the countdown the largest thing on screen. Screen readers
/// hear it as one sentence ("Asr in 2:08:00").
class NextPrayerCard extends StatelessWidget {
  const NextPrayerCard({super.key, required this.now, required this.next});

  final DateTime now;

  /// Null after the last prayer the timetable has: the card is left out.
  final NextPrayerStart? next;

  @override
  Widget build(BuildContext context) {
    final (:prayer, :start) = next ?? (prayer: null, start: null);
    if (prayer == null || start == null) return const SizedBox.shrink();
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colour = theme.colorScheme.onPrimaryContainer;
    final name = prayerName(text, prayer);
    final left = formatCountdown(start.difference(now));
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Semantics(
        label: text.nextPrayerIn(name, left),
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: withWeight(
                  theme.textTheme.titleLarge?.copyWith(color: colour),
                  FontWeight.w500,
                ),
              ),
              ClockText(
                left,
                style: withWeight(
                  theme.textTheme.displayMedium?.copyWith(color: colour),
                  FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
