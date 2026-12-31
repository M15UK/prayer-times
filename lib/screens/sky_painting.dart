import 'dart:math' show max, min;

import 'package:flutter/material.dart';

/// A painting behind the Times tab: its file, where its subject (the town,
/// the skyline) starts and ends, as shares of its height from the top,
/// measured on the file, and the colour of its ground at the bottom, which
/// carries on down the page where the painting stops short.
typedef Painting = ({
  String asset,
  double subjectTop,
  double subjectBottom,
  Color ground,
});

/// Marks the painting's picture.
const paintingKey = ValueKey('painting');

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
class SkyPainting extends StatelessWidget {
  const SkyPainting({super.key, required this.painting, this.marks});

  final Painting painting;

  /// The measured countdown and times; until then, the estimates above.
  final PaintingMarks? marks;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final (:asset, :subjectTop, :subjectBottom, :ground) = painting;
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
      final top = landing - subjectTop * height;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(child: ColoredBox(color: ground)),
          Positioned(
            top: top,
            left: (screen.maxWidth - width) / 2,
            width: width,
            height: height,
            child: Image.asset(
              asset,
              key: paintingKey,
              fit: BoxFit.fill,
              // Decoded at the size it is drawn, not the file's full size.
              cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                  .ceil(),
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
        ],
      );
    },
  );
}
