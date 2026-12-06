import 'package:flutter/material.dart';

import 'package:prayer_times/data/timetable.dart';

/// Where the horizon sits on the full-screen alert, as a share of the
/// screen's height from the top. The sky paintings put theirs here too.
const horizonAt = 0.7;

/// One prayer's sky, top to horizon, and its land, horizon to bottom.
typedef AlertSky = ({List<Color> colours, List<Color> ground});

/// The sky at [prayer], a little deeper in the dark theme.
AlertSky skyOf(Prayer prayer, Brightness brightness) {
  final sky = _skies[prayer]!;
  if (brightness == Brightness.light) return sky;
  Color deeper(Color colour) => Color.lerp(colour, Colors.black, 0.25)!;
  return (
    colours: sky.colours.map(deeper).toList(),
    ground: sky.ground.map(deeper).toList(),
  );
}

// shortcut: painted gradients stand in for the alert page's six paintings;
// once they are added, show each one as an Image.asset under the same shade.
const Map<Prayer, AlertSky> _skies = {
  Prayer.fajr: (
    colours: [
      Color(0xFF0F1430),
      Color(0xFF1E2B52),
      Color(0xFF3A5585),
      Color(0xFF8C7A9E),
    ],
    ground: [Color(0xFF141B33), Color(0xFF0B0F1F)],
  ),
  Prayer.sunrise: (
    colours: [
      Color(0xFF2F5F9E),
      Color(0xFF5F8DC4),
      Color(0xFFD9A577),
      Color(0xFFF7CF8E),
    ],
    ground: [Color(0xFF3A2A22), Color(0xFF1A120E)],
  ),
  Prayer.dhuhr: (
    colours: [
      Color(0xFF123F86),
      Color(0xFF2462B8),
      Color(0xFF4F8ED8),
      Color(0xFF8DB8EC),
    ],
    ground: [Color(0xFF2A2620), Color(0xFF14110D)],
  ),
  Prayer.asr: (
    colours: [
      Color(0xFF24508C),
      Color(0xFF4D6585),
      Color(0xFFB98A4E),
      Color(0xFFD9A55C),
    ],
    ground: [Color(0xFF3A2A18), Color(0xFF1A120A)],
  ),
  Prayer.maghrib: (
    colours: [
      Color(0xFF3B1E4C),
      Color(0xFF9E3A3A),
      Color(0xFFE3733A),
      Color(0xFFF7B25E),
    ],
    ground: [Color(0xFF4A1F24), Color(0xFF2B1216)],
  ),
  Prayer.isha: (
    colours: [
      Color(0xFF0A0E27),
      Color(0xFF1B1C4A),
      Color(0xFF2C2760),
      Color(0xFF3A2D68),
    ],
    ground: [Color(0xFF0E0D22), Color(0xFF06060F)],
  ),
};

/// The whole page's background: [sky] down to the horizon, a sharp edge,
/// then the land, under a light shade so white words always read.
class AlertSkyBackground extends StatelessWidget {
  const AlertSkyBackground({super.key, required this.sky});

  final AlertSky sky;

  @override
  Widget build(BuildContext context) {
    final [top, middle, low, glow] = sky.colours;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, middle, low, glow, ...sky.ground],
          // The repeated stop makes the horizon a sharp line.
          stops: const [0, 0.32, 0.58, horizonAt, horizonAt, 1],
        ),
      ),
      child: const DecoratedBox(
        decoration: BoxDecoration(color: Color(0x2E000000)),
      ),
    );
  }
}
