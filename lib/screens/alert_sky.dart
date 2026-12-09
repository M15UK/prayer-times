import 'dart:math' show max;

import 'package:flutter/material.dart';

import 'package:prayer_times/data/timetable.dart';

/// Where the horizon sits on the full-screen alert, as a share of the
/// screen's height from the top: the minute line runs along it, and each
/// painting's ridge line is placed on it.
const horizonAt = 0.55;

/// Where the six paintings' ridge line is, as a share of their height (all
/// alike, measured on the files), and their height for their width.
const alertRidge = 0.49;
const alertPictureAspect = 3040 / 1408;

/// One prayer's painting, with its sky's colours (top to horizon) and its
/// land's (horizon to bottom) for the page's ground and the Stop button.
typedef AlertSky = ({String picture, List<Color> colours, List<Color> ground});

/// The sky at [prayer], its colours a little deeper in the dark theme.
AlertSky skyOf(Prayer prayer, Brightness brightness) {
  final sky = _skies[prayer]!;
  if (brightness == Brightness.light) return sky;
  Color deeper(Color colour) => Color.lerp(colour, Colors.black, 0.25)!;
  return (
    picture: sky.picture,
    colours: sky.colours.map(deeper).toList(),
    ground: sky.ground.map(deeper).toList(),
  );
}

const Map<Prayer, AlertSky> _skies = {
  Prayer.fajr: (
    picture: 'assets/backgrounds/alert_fajr.jpg',
    colours: [
      Color(0xFF0F1430),
      Color(0xFF1E2B52),
      Color(0xFF3A5585),
      Color(0xFF8C7A9E),
    ],
    ground: [Color(0xFF141B33), Color(0xFF0B0F1F)],
  ),
  Prayer.sunrise: (
    picture: 'assets/backgrounds/alert_sunrise.jpg',
    colours: [
      Color(0xFF2F5F9E),
      Color(0xFF5F8DC4),
      Color(0xFFD9A577),
      Color(0xFFF7CF8E),
    ],
    ground: [Color(0xFF3A2A22), Color(0xFF1A120E)],
  ),
  Prayer.dhuhr: (
    picture: 'assets/backgrounds/alert_dhuhr.jpg',
    colours: [
      Color(0xFF123F86),
      Color(0xFF2462B8),
      Color(0xFF4F8ED8),
      Color(0xFF8DB8EC),
    ],
    ground: [Color(0xFF2A2620), Color(0xFF14110D)],
  ),
  Prayer.asr: (
    picture: 'assets/backgrounds/alert_asr.jpg',
    colours: [
      Color(0xFF24508C),
      Color(0xFF4D6585),
      Color(0xFFB98A4E),
      Color(0xFFD9A55C),
    ],
    ground: [Color(0xFF3A2A18), Color(0xFF1A120A)],
  ),
  Prayer.maghrib: (
    picture: 'assets/backgrounds/alert_maghrib.jpg',
    colours: [
      Color(0xFF3B1E4C),
      Color(0xFF9E3A3A),
      Color(0xFFE3733A),
      Color(0xFFF7B25E),
    ],
    ground: [Color(0xFF4A1F24), Color(0xFF2B1216)],
  ),
  Prayer.isha: (
    picture: 'assets/backgrounds/alert_isha.jpg',
    colours: [
      Color(0xFF0A0E27),
      Color(0xFF1B1C4A),
      Color(0xFF2C2760),
      Color(0xFF3A2D68),
    ],
    ground: [Color(0xFF0E0D22), Color(0xFF06060F)],
  ),
};

/// The whole page's background: the prayer's painting, covering the screen
/// with its ridge line on the horizon, under a light shade so white words
/// always read.
class AlertSkyBackground extends StatelessWidget {
  const AlertSkyBackground({super.key, required this.sky});

  final AlertSky sky;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final horizon = box.maxHeight * horizonAt;
      // As tall as it must be to reach the top, the bottom and both sides.
      final height = [
        box.maxWidth * alertPictureAspect,
        horizon / alertRidge,
        (box.maxHeight - horizon) / (1 - alertRidge),
      ].reduce(max);
      final width = height / alertPictureAspect;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            top: horizon - alertRidge * height,
            left: (box.maxWidth - width) / 2,
            width: width,
            height: height,
            child: Image.asset(
              sky.picture,
              fit: BoxFit.fill,
              // Decoded at the size it is drawn, not the file's full size.
              cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                  .ceil(),
              gaplessPlayback: true,
            ),
          ),
          const Positioned.fill(child: ColoredBox(color: Color(0x2E000000))),
        ],
      );
    },
  );
}
