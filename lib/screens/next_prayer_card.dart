import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/clock_text.dart';

/// The countdown's size: well above the largest text (57), to read at a
/// glance.
const _countdownSize = 72.0;

/// The next prayer and when it starts.
typedef NextPrayerStart = ({Prayer prayer, tz.TZDateTime start});

/// The top of the Times tab: "Asr in" over the time left, centred, in white on
/// the style's painting. Screen readers hear it as one sentence ("Asr in
/// 2:08:00").
class NextPrayerCard extends StatelessWidget {
  const NextPrayerCard({
    super.key,
    required this.now,
    required this.next,
    this.countdownKey,
  });

  final DateTime now;

  /// Null after the last prayer the timetable has: the card is left out.
  final NextPrayerStart? next;

  /// Marks the countdown, so the painting behind can be fitted under it.
  final Key? countdownKey;

  @override
  Widget build(BuildContext context) {
    final next = this.next;
    if (next == null) return const SizedBox.shrink();
    final (:prayer, :start) = next;
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = prayerName(text, prayer);
    final left = localDigits(
      formatCountdown(start.difference(now)),
      text.localeName,
    );
    // Large and a little thick, or bold when the phone asks for bold text.
    final weight = MediaQuery.boldTextOf(context)
        ? FontWeight.w700
        : FontWeight.w500;
    return Padding(
      // Room under it for the painting's sky.
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 89),
      child: Semantics(
        label: text.nextPrayerIn(name, left),
        excludeSemantics: true,
        child: Column(
          children: [
            Text(
              text.prayerIn(name),
              style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
            ),
            // Shrinks rather than breaks onto two lines at the largest text
            // sizes.
            FittedBox(
              key: countdownKey,
              fit: BoxFit.scaleDown,
              child: ClockText(
                left,
                style: withWeight(
                  theme.textTheme.displayLarge?.copyWith(
                    color: Colors.white,
                    fontSize: _countdownSize,
                    fontFeatures: naturalDigits,
                  ),
                  weight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
