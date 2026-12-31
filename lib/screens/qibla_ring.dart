import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The compass ring's colours: its lines and letters, the disc behind them,
/// the way still to turn, and all of it once facing the Qibla.
typedef QiblaColours = ({Color ink, Color disc, Color turn, Color facing});

/// The Qibla compass: a ring of directions that stays with the ground as the
/// phone turns, the Kaaba on it, and an arrow to it from the middle. The mark
/// at the top is where the phone points.
class QiblaRing extends StatelessWidget {
  const QiblaRing({
    super.key,
    required this.size,
    required this.heading,
    required this.turn,
    required this.isFacing,
    required this.letters,
    required this.colours,
    this.letterStyle,
  });

  /// Its width; it is a little taller, for the mark above it.
  final double size;

  /// Where the phone points, clockwise from north, and how far from there to
  /// the Qibla (left is below zero), in degrees.
  final double heading;
  final double turn;
  final bool isFacing;

  /// North, east, south and west, one letter each.
  final List<String> letters;
  final QiblaColours colours;
  final TextStyle? letterStyle;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(size, size * (1 + _markShare)),
      painter: _RingPainter(this),
    ),
  );
}

/// The room above the disc for the mark, as a share of the ring's width.
const _markShare = 0.09;

/// The drawing was designed on a disc this wide; every measure below is in
/// its units.
const _designSize = 348.0;

const _radius = 148.0;
const _tickEvery = 6;
const _longTickEvery = 30;

double _radians(double degrees) => degrees * math.pi / 180;

class _RingPainter extends CustomPainter {
  const _RingPainter(this.ring);

  final QiblaRing ring;

  @override
  void paint(Canvas canvas, Size size) {
    final (:ink, :disc, :turn, :facing) = ring.colours;
    final accent = ring.isFacing ? facing : ink;
    canvas
      ..translate(size.width / 2, size.height - size.width / 2)
      ..scale(size.width / _designSize)
      ..drawCircle(Offset.zero, _designSize / 2, Paint()..color = disc)
      ..drawCircle(
        Offset.zero,
        _radius,
        _line(ring.isFacing ? 3 : 1.5)
          ..color = accent.withValues(alpha: ring.isFacing ? 0.9 : 0.35),
      );
    _paintTicks(canvas, ink);
    _paintLetters(canvas, ink);
    // The mark where the phone points.
    canvas.drawPath(
      Path()..addPolygon(const [
        Offset(0, -183),
        Offset(-11, -200),
        Offset(11, -200),
      ], true),
      Paint()..color = accent,
    );
    if (!ring.isFacing) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: _radius),
        -math.pi / 2,
        _radians(ring.turn),
        false,
        _line(5)..color = turn,
      );
    }
    _paintArrow(canvas, accent);
    _paintKaaba(canvas, ink, ring.isFacing ? facing : Colors.white);
  }

  Paint _line(double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width;

  /// The point [distance] from the middle, [degrees] clockwise from the top.
  Offset _at(double degrees, double distance) => Offset(
    math.sin(_radians(degrees)) * distance,
    -math.cos(_radians(degrees)) * distance,
  );

  void _paintTicks(Canvas canvas, Color ink) {
    for (var degrees = 0; degrees < 360; degrees += _tickEvery) {
      final isLong = degrees % _longTickEvery == 0;
      final onScreen = degrees - ring.heading;
      canvas.drawLine(
        _at(onScreen, _radius - 6),
        _at(onScreen, _radius - (isLong ? 20 : 13)),
        _line(isLong ? 2 : 1.2)
          ..color = ink.withValues(alpha: isLong ? 0.85 : 0.4),
      );
    }
  }

  void _paintLetters(Canvas canvas, Color ink) {
    for (final (index, letter) in ring.letters.indexed) {
      final painter = TextPainter(
        text: TextSpan(
          text: letter,
          style: ring.letterStyle?.copyWith(color: ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final centre = _at(index * 90 - ring.heading, _radius - 40);
      painter
        ..paint(canvas, centre - Offset(painter.width / 2, painter.height / 2))
        ..dispose();
    }
  }

  void _paintArrow(Canvas canvas, Color colour) {
    canvas
      ..save()
      ..rotate(_radians(ring.turn))
      ..drawPath(
        Path()..addPolygon(const [
          Offset(0, -92),
          Offset(17, 22),
          Offset(0, 11),
          Offset(-17, 22),
        ], true),
        Paint()..color = colour,
      )
      ..restore();
  }

  /// The Kaaba on a round marker, always upright.
  void _paintKaaba(Canvas canvas, Color ink, Color marker) {
    final centre = _at(ring.turn, _radius);
    canvas
      ..drawCircle(centre, 29, Paint()..color = marker)
      ..drawCircle(centre, 29, _line(1.5)..color = ink.withValues(alpha: 0.35))
      ..save()
      ..translate(centre.dx, centre.dy)
      ..scale(0.82);
    for (final (colour, corners) in _kaaba) {
      canvas.drawPath(
        Path()..addPolygon(corners, true),
        Paint()..color = Color(colour),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      ring.heading != old.ring.heading ||
      ring.turn != old.ring.turn ||
      ring.isFacing != old.ring.isFacing ||
      ring.size != old.ring.size ||
      ring.colours != old.ring.colours ||
      ring.letterStyle != old.ring.letterStyle ||
      ring.letters.join() != old.ring.letters.join();
}

/// The Kaaba, drawn from its two walls, the gold band round them and the
/// door.
const _kaaba = [
  (
    0xFF15141A,
    [Offset(-20, -20), Offset(8, -24), Offset(8, 22), Offset(-20, 20)],
  ),
  (
    0xFF2A2833,
    [Offset(8, -24), Offset(22, -19), Offset(22, 18), Offset(8, 22)],
  ),
  (
    0xFFE2B657,
    [Offset(-20, -10.5), Offset(8, -13.6), Offset(8, -7.6), Offset(-20, -5)],
  ),
  (
    0xFFB98F3C,
    [Offset(8, -13.6), Offset(22, -10), Offset(22, -4.6), Offset(8, -7.6)],
  ),
  (
    0xFFE2B657,
    [Offset(-3, 3), Offset(4, 2.6), Offset(4, 21.7), Offset(-3, 21.2)],
  ),
];
