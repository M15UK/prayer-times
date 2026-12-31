import 'dart:math' show max, min;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// A painting behind the Times and Qibla tabs: its file, the file of the sky
/// above it (tool/extend_skies.py paints it), where its subject (the town,
/// the skyline) starts and ends, as shares of its height from the top,
/// measured on the file, and the colour at its very bottom, which carries on
/// where the painting stops short.
typedef Painting = ({
  String asset,
  String skyAsset,
  double subjectTop,
  double subjectBottom,
  Color ground,
});

/// Marks the painting's picture, and the sky above it.
const paintingKey = ValueKey('painting');
const skyAboveKey = ValueKey('sky above');

/// Where the countdown really ends and the times really begin on screen, as
/// if the Times tab were not scrolled: measured once drawn, as fonts differ
/// from phone to phone.
typedef PaintingMarks = ({double countdownFoot, double timesTop});

/// Every painting's height for its width (1344 × 3168).
const paintingAspect = 3168 / 1344;

/// How far under the countdown a painting's subject starts: a little.
const _subjectBelowCountdown = 50.0;

/// Until they are measured: the foot of the countdown and the top of the
/// first words under the painting (the place's name), below the status bar,
/// at normal text size, and where the subject then starts.
const countdownFootBelowStatusBar = 163.0;
const timesTopBelowStatusBar = 355.0;
const paintingSubjectBelowStatusBar =
    countdownFootBelowStatusBar + _subjectBelowCountdown;

/// Looking up at the sky, for the Qibla tab: where the subject then starts,
/// as a share of the screen's height, clear of the compass ring above it.
const _subjectLookingUp = 0.745;

/// The bottom share of a painting that fades into its ground's colour, so no
/// edge shows where it stops short of the screen's bottom.
const _fade = 0.15;

/// The least room kept between a subject and the countdown or the words.
const _clearance = 4.0;

/// How far all of these move down per step of the phone's text size: the
/// "Fajr in" line and the countdown grow; the tabs and the gaps do not.
const _textPartOfCountdown = 109.0;

/// A style's painting behind the Times tab, fitted to any screen: tall or
/// short, narrow or wide, upright or sideways. It spans the width, reaches
/// the top, keeps its shape, and puts its subject just under the
/// countdown. A tall subject (Riyadh's skyline) moves up rather than run
/// into the times, but never into the countdown; and the painting only grows
/// to reach the bottom of the screen while its subject still clears the
/// times; otherwise its ground's colour carries on below it.
///
/// [lookUp] moves it, from there (0) to a view of the sky (1): the subject
/// low on the screen, with its ground darkened under the Qibla tab's words.
class SkyPainting extends StatelessWidget {
  const SkyPainting({
    super.key,
    required this.painting,
    this.marks,
    this.lookUp = 0,
  });

  final Painting painting;

  /// The measured countdown and times; until then, the estimates above.
  final PaintingMarks? marks;

  final double lookUp;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final (:asset, :skyAsset, :subjectTop, :subjectBottom, :ground) =
          painting;
      final textGrowth = MediaQuery.textScalerOf(context).scale(1) - 1;
      final shift =
          MediaQuery.paddingOf(context).top + _textPartOfCountdown * textGrowth;
      final (:countdownFoot, :timesTop) =
          marks ??
          (
            countdownFoot: shift + countdownFootBelowStatusBar,
            timesTop: shift + timesTopBelowStatusBar,
          );
      final countdown = countdownFoot + _clearance;
      final times = timesTop - _clearance;
      final subject = subjectBottom - subjectTop;
      // As small as it can be while it still spans the screen's width.
      final smallest = screen.maxWidth * paintingAspect;
      final landing = max(
        countdown,
        min(countdownFoot + _subjectBelowCountdown, times - subject * smallest),
      );
      final height = max(
        max(smallest, landing / subjectTop),
        min(
          (screen.maxHeight - landing) / (1 - subjectTop),
          (times - landing) / subject,
        ),
      );
      final width = height / paintingAspect;
      final low = max(landing, _subjectLookingUp * screen.maxHeight);
      final top = lerpDouble(landing, low, lookUp)! - subjectTop * height;
      final left = (screen.maxWidth - width) / 2;
      // Decoded at the size they are drawn, not the files' full size.
      final cacheWidth = (width * MediaQuery.devicePixelRatioOf(context))
          .ceil();
      // The sky above is square; stretched on a screen taller than any yet.
      final skyHeight = max(width, top + 1);
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(child: ColoredBox(color: ground)),
          // Always there, so it is ready before the painting glides down. It
          // reaches a little under the painting, so no gap shows between them.
          Positioned(
            top: top + 1 - skyHeight,
            left: left,
            width: width,
            height: skyHeight,
            child: Image.asset(
              skyAsset,
              key: skyAboveKey,
              fit: BoxFit.fill,
              cacheWidth: cacheWidth,
              gaplessPlayback: true,
            ),
          ),
          Positioned(
            top: top,
            left: left,
            width: width,
            height: height,
            child: Image.asset(
              asset,
              key: paintingKey,
              fit: BoxFit.fill,
              cacheWidth: cacheWidth,
              gaplessPlayback: true,
            ),
          ),
          if (top + height < screen.maxHeight)
            Positioned(
              top: top + (1 - _fade) * height,
              left: 0,
              right: 0,
              height: _fade * height + 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [ground.withValues(alpha: 0), ground],
                  ),
                ),
              ),
            ),
          if (lookUp > 0)
            Positioned(
              top: low,
              left: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.55, 1],
                    colors: [
                      ground.withValues(alpha: 0),
                      ground.withValues(alpha: 0.85 * lookUp),
                      ground.withValues(alpha: lookUp),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
