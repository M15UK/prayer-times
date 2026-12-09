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

/// The top of the Times tab, the same in every style: "Asr in" over the time
/// left, centred on a full-width band that ends in a thin horizon line and a
/// soft glow. Only the band's colour changes: Sky's sky, or the style's
/// quiet card colour with dark words. Screen readers hear it as one sentence
/// ("Asr in 2:08:00").
class NextPrayerCard extends StatelessWidget {
  const NextPrayerCard({
    super.key,
    required this.now,
    required this.next,
    this.field,
    this.onPicture = false,
    this.countdownKey,
  });

  final DateTime now;

  /// Null after the last prayer the timetable has: the card is left out.
  final NextPrayerStart? next;

  /// Sky's colour for now: the band is that sky, lighter towards the
  /// horizon, with white words. Null: the style's card colour, dark words.
  final Color? field;

  /// True when Sky's painting shows behind: the band is see-through, with no
  /// drawn horizon, since the painting has its own.
  final bool onPicture;

  /// Marks the countdown, so the painting behind can be fitted under it.
  final Key? countdownKey;

  @override
  Widget build(BuildContext context) {
    final next = this.next;
    if (next == null) return const SizedBox.shrink();
    final (:prayer, :start) = next;
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final field = this.field;
    final name = prayerName(text, prayer);
    final left = localDigits(
      formatCountdown(start.difference(now)),
      text.localeName,
    );
    // Large and a little thick, or bold when the phone asks for bold text.
    final weight = MediaQuery.boldTextOf(context)
        ? FontWeight.w700
        : FontWeight.w500;
    final colours = theme.colorScheme;
    // The band's colours: Sky's, or the style's plain card colour.
    final top = onPicture
        ? Colors.transparent
        : field ?? colours.surfaceContainerLow;
    final horizon = field == null || onPicture ? top : skyNearHorizon(field);
    final ink = field == null ? colours.onSurface : Colors.white;
    final softInk = field == null ? colours.onSurfaceVariant : Colors.white;
    final line = onPicture
        ? Colors.transparent
        : field == null
        ? colours.outlineVariant
        : Colors.white.withValues(alpha: 0.5);
    final content = Semantics(
      label: text.nextPrayerIn(name, left),
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            text.prayerIn(name),
            style: theme.textTheme.titleLarge?.copyWith(color: softInk),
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
                  color: ink,
                  fontSize: _countdownSize,
                ),
                weight,
              ),
            ),
          ),
        ],
      ),
    );
    return Column(
      children: [
        AnimatedContainer(
          duration: skyFade(context),
          // On Sky a real sky: its colour above, lighter towards the horizon.
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top, horizon],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
          child: Column(
            children: [
              content,
              const SizedBox(height: 28),
              // The horizon: a thin line where the band meets the ground.
              Container(height: 1, color: line),
            ],
          ),
        ),
        // The band's glow on the ground, fading into the page.
        AnimatedContainer(
          duration: skyFade(context),
          height: 40,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              // None on a painting: a see-through glow would show as a dark
              // shadow with a hard top edge.
              colors: [
                horizon.withValues(alpha: onPicture ? 0 : 0.35),
                horizon.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
