import 'dart:math' show max, min;

import 'package:flutter/material.dart';

/// A painting behind the Times tab: its file, and where its subject (the
/// town, the skyline) starts and ends, as shares of its height from the top,
/// measured on the file.
typedef Painting = ({String asset, double subjectTop, double subjectBottom});

/// Every painting's height for its width (1344 × 3168).
const paintingAspect = 3168 / 1344;

/// Where a painting's subject starts on screen, below the status bar, at
/// normal text size: a little under the countdown.
const paintingSubjectBelowStatusBar = 229.0;

/// The foot of the countdown, below the status bar, at normal text size.
const countdownFootBelowStatusBar = 163.0;

/// The top of the first words under the painting (the place's name), below
/// the status bar, at normal text size.
const timesTopBelowStatusBar = 355.0;

/// The least room kept between a subject and the countdown or the words.
const _clearance = 4.0;

/// How far all of these move down per step of the phone's text size: the
/// "Fajr in" line and the countdown grow; the tabs and the gaps do not.
const _textPartOfCountdown = 109.0;

/// A style's painting behind the Times tab, fitted to any screen: tall or
/// short, narrow or wide, upright or sideways. It always spans the width and
/// reaches the top, keeps its shape, and puts its subject just under the
/// countdown. A tall subject (Riyadh's skyline) moves up rather than run
/// into the times, but never into the countdown; and the painting only grows
/// to reach the bottom of the screen while its subject still clears the
/// times; otherwise the black page shows below it.
class SkyPainting extends StatelessWidget {
  const SkyPainting({super.key, required this.painting});

  final Painting painting;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final (:asset, :subjectTop, :subjectBottom) = painting;
      final textGrowth = MediaQuery.textScalerOf(context).scale(1) - 1;
      final shift =
          MediaQuery.paddingOf(context).top + _textPartOfCountdown * textGrowth;
      final countdown = shift + countdownFootBelowStatusBar + _clearance;
      final times = shift + timesTopBelowStatusBar - _clearance;
      final subject = subjectBottom - subjectTop;
      // As small as it can be while it still spans the screen's width.
      final smallest = screen.maxWidth * paintingAspect;
      final landing = max(
        countdown,
        min(shift + paintingSubjectBelowStatusBar, times - subject * smallest),
      );
      final height = max(
        max(smallest, landing / subjectTop),
        min(
          (screen.maxHeight - landing) / (1 - subjectTop),
          (times - landing) / subject,
        ),
      );
      final width = height / paintingAspect;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            top: landing - subjectTop * height,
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
