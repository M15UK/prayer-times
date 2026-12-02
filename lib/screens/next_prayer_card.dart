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

/// The top of the Times tab: "Asr in" over the time left, the countdown the
/// largest thing on screen. Screen readers hear it as one sentence ("Asr in
/// 2:08:00").
class NextPrayerCard extends StatelessWidget {
  const NextPrayerCard({
    super.key,
    required this.now,
    required this.next,
    this.field,
  });

  final DateTime now;

  /// Null after the last prayer the timetable has: the card is left out.
  final NextPrayerStart? next;

  /// Sky's colour for now: the countdown sits on it, edge to edge, in
  /// white, above a thin horizon line. Null: a plain card in ink.
  final Color? field;

  @override
  Widget build(BuildContext context) {
    final next = this.next;
    if (next == null) return const SizedBox.shrink();
    final (:prayer, :start) = next;
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final field = this.field;
    final name = prayerName(text, prayer);
    final left = formatCountdown(start.difference(now));
    // Light and large, unless the phone asks for bold text.
    final weight = MediaQuery.boldTextOf(context)
        ? FontWeight.w700
        : FontWeight.w300;
    final content = Semantics(
      label: text.nextPrayerIn(name, left),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: field == null
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Text(
            text.prayerIn(name),
            style: theme.textTheme.titleLarge?.copyWith(
              color: field == null
                  ? theme.colorScheme.onSurfaceVariant
                  : Colors.white,
            ),
          ),
          // Shrinks rather than breaks onto two lines at the largest text
          // sizes.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: ClockText(
              left,
              style: withWeight(
                theme.textTheme.displayLarge?.copyWith(
                  color: field == null
                      ? theme.colorScheme.onSurface
                      : Colors.white,
                ),
                weight,
              ),
            ),
          ),
        ],
      ),
    );
    if (field == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: content,
        ),
      );
    }
    return AnimatedContainer(
      duration: skyFade(context),
      color: field,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
      child: Column(
        children: [
          content,
          const SizedBox(height: 28),
          // The horizon: a thin light line where the sky meets the ground.
          Container(height: 1, color: Colors.white.withValues(alpha: 0.5)),
        ],
      ),
    );
  }
}
