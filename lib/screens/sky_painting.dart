import 'dart:math' show max;

import 'package:flutter/material.dart';

/// Every Times tab painting's height for its width (1344 × 3168).
const skyPictureAspect = 3168 / 1344;

/// Where a painting's horizon sits, as a share of its height from the top.
const skyPictureHorizon = 0.386;

/// Where the horizon (the far hills) goes on screen, below the status bar, at
/// normal text size: behind the foot of the countdown, so the town sits just
/// under it.
const skyHorizonBelowStatusBar = 150.0;

/// How much the horizon moves down per step of the phone's text size: the
/// "Fajr in" line and the countdown grow, the tabs and the gaps do not.
const _textPartOfHorizon = 109.0;

/// Sky's painting behind the Times tab, fitted to any screen: tall or short,
/// narrow or wide, upright or sideways. It always covers the whole screen,
/// keeps its shape, and puts its horizon (the town) just under the
/// countdown; the sky above and the dark hillside below give way first.
class SkyPainting extends StatelessWidget {
  const SkyPainting({super.key, required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final textGrowth = MediaQuery.textScalerOf(context).scale(1) - 1;
      final horizon =
          MediaQuery.paddingOf(context).top +
          skyHorizonBelowStatusBar +
          _textPartOfHorizon * textGrowth;
      // As tall as it must be to reach the top, the bottom and both sides.
      final height = max(
        screen.maxWidth * skyPictureAspect,
        max(
          horizon / skyPictureHorizon,
          (screen.maxHeight - horizon) / (1 - skyPictureHorizon),
        ),
      );
      final width = height / skyPictureAspect;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            top: horizon - skyPictureHorizon * height,
            left: (screen.maxWidth - width) / 2,
            width: width,
            height: height,
            child: Image.asset(
              asset,
              fit: BoxFit.fill,
              // Decoded at the size it is drawn, not the file's full size.
              cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                  .ceil(),
              gaplessPlayback: true,
            ),
          ),
        ],
      );
    },
  );
}
