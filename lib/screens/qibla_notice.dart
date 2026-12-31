import 'package:flutter/material.dart';

import 'package:prayer_times/screens/app_theme.dart';

/// What is wrong with the compass, and perhaps why and what to do: a dark
/// glass card under the number, where the user is already looking, lettered in
/// the app's own font in both languages. Screen readers say it as it comes.
class QiblaNotice extends StatelessWidget {
  const QiblaNotice({
    super.key,
    required this.icon,
    required this.words,
    this.advice,
    required this.onSky,
  });

  final IconData icon;
  final String words;
  final String? advice;

  /// True on a painting, which shows through the card.
  final bool onSky;

  static const _iconSize = 22.0;
  static const _gap = 8.0;

  static const _gold = Color(0xFFFFD58A);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: onSky ? glass : solidGlass,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: _gold, size: _iconSize),
                const SizedBox(width: _gap),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        words,
                        textAlign: TextAlign.center,
                        style: onGlass(
                          context,
                          theme.titleMedium,
                          FontWeight.w400,
                        ),
                      ),
                      if (advice case final advice?)
                        Text(
                          advice,
                          textAlign: TextAlign.center,
                          style: onGlass(
                            context,
                            theme.bodyMedium,
                            FontWeight.w300,
                            ink: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                    ],
                  ),
                ),
                // As much room as the icon takes, so the words stand in the
                // middle, under the number.
                const SizedBox(width: _gap + _iconSize),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
