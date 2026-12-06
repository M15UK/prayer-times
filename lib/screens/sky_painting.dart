import 'dart:math' show max, min;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// A painting behind the Times tab: its file, where its subject (the town,
/// the skyline) starts and ends, as shares of its height from the top
/// (measured on the file), and how big it is drawn: 1 spans the screen's
/// width, less is zoomed out, with soft sides.
typedef Painting = ({
  String asset,
  double subjectTop,
  double subjectBottom,
  double zoom,
});

/// Marks the painting itself, apart from its soft sides.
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

/// The bottom share of a painting that fades into the black page, so no
/// edge shows where it stops short of the screen's bottom.
const _fade = 0.15;

/// The share of a zoomed-out painting's width, at each side, that fades into
/// its soft sides.
const _feather = 0.08;

/// The least room kept between a subject and the countdown or the words.
const _clearance = 4.0;

/// How far all of these move down per step of the phone's text size: the
/// "Fajr in" line and the countdown grow; the tabs and the gaps do not.
const _textPartOfCountdown = 109.0;

/// A style's painting behind the Times tab, fitted to any screen: tall or
/// short, narrow or wide, upright or sideways. It spans the width (or, zoomed
/// out, sits in the middle with a soft, blurred copy of itself at the sides),
/// reaches the top, keeps its shape, and puts its subject just under the
/// countdown. A tall subject (Riyadh's skyline) moves up rather than run
/// into the times, but never into the countdown; and the painting only grows
/// to reach the bottom of the screen while its subject still clears the
/// times; otherwise the black page shows below it.
class SkyPainting extends StatelessWidget {
  const SkyPainting({super.key, required this.painting, this.marks});

  final Painting painting;

  /// The measured countdown and times; until then, the estimates above.
  final PaintingMarks? marks;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final (:asset, :subjectTop, :subjectBottom, :zoom) = painting;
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
      // As small as it can be: spanning the screen's width, or zoomed out.
      final smallest = screen.maxWidth * paintingAspect * zoom;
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
      final softSides = width < screen.maxWidth;
      final picture = Image.asset(
        asset,
        key: paintingKey,
        fit: BoxFit.fill,
        // Decoded at the size it is drawn, not the file's full size.
        cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).ceil(),
        gaplessPlayback: true,
      );
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Zoomed out: the same painting stretched to the edges and blurred,
          // so its colours carry on at the sides, row by row.
          if (softSides)
            Positioned(
              top: top,
              left: 0,
              right: 0,
              height: height,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Image.asset(
                  asset,
                  fit: BoxFit.fill,
                  cacheWidth: 160, // blurred anyway
                  gaplessPlayback: true,
                ),
              ),
            ),
          Positioned(
            top: top,
            left: (screen.maxWidth - width) / 2,
            width: width,
            height: height,
            // Its sides fade into the soft copy, so no edge shows.
            child: softSides
                ? ShaderMask(
                    blendMode: BlendMode.dstIn,
                    // One function, not a new one each second as the
                    // countdown ticks, so the blur isn't drawn again.
                    shaderCallback: _featherSides,
                    child: picture,
                  )
                : picture,
          ),
          if (top + height < screen.maxHeight)
            Positioned(
              top: top + (1 - _fade) * height,
              left: 0,
              right: 0,
              height: _fade * height + 1,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Colors.black],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Fades a zoomed-out painting's sides into its soft, blurred copy.
Shader _featherSides(Rect bounds) => const LinearGradient(
  colors: [Color(0x00FFFFFF), Colors.white, Colors.white, Color(0x00FFFFFF)],
  stops: [0, _feather, 1 - _feather, 1],
).createShader(bounds);
