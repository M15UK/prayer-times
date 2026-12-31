import 'dart:async';
import 'dart:developer' show log;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import 'package:prayer_times/data/compass.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/qibla.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/clock_text.dart';
import 'package:prayer_times/screens/qibla_notice.dart';
import 'package:prayer_times/screens/qibla_ring.dart';

/// Light green on the sky once facing the Qibla, and the sun's gold for the
/// way still to turn.
const _facingOnSky = Color(0xFF7FE3B4);
const _turnOnSky = Color(0xFFFFD58A);
const _discOnSky = Color(0x4D101A33);

/// The Qibla tab: how far to turn, the compass ring, and where from. It
/// reads the compass only while it is open and on screen, and buzzes once
/// each time the phone comes to face the Qibla.
class QiblaTab extends StatefulWidget {
  const QiblaTab({
    super.key,
    required this.at,
    required this.place,
    required this.compass,
    required this.buzz,
    required this.onSky,
  });

  /// Where the user is, and its name.
  final GeoPoint at;
  final String place;

  /// The phone's compass at a place, corrected to true north.
  final Stream<CompassReading> Function(GeoPoint at) compass;
  final Future<void> Function() buzz;

  /// True on a painting or Sky's colour: light words.
  final bool onSky;

  @override
  State<QiblaTab> createState() => _QiblaTabState();
}

class _QiblaTabState extends State<QiblaTab> {
  StreamSubscription<CompassReading>? _readings;
  late final AppLifecycleListener _lifecycle;

  /// The latest reading; null until the first, and with no compass.
  CompassReading? _reading;
  var _hasCompass = true;
  var _isFacing = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _listen, onHide: _stop);
    _listen();
  }

  @override
  void didUpdateWidget(QiblaTab old) {
    super.didUpdateWidget(old);
    if (widget.at == old.at) return;
    _stop();
    _listen();
  }

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    super.dispose();
  }

  void _listen() => _readings ??= widget
      .compass(widget.at)
      .listen(
        _read,
        onError: (Object error, StackTrace stack) {
          log('No compass to read', error: error, stackTrace: stack);
          setState(() => _hasCompass = false);
        },
      );

  void _stop() {
    unawaited(_readings?.cancel());
    _readings = null;
  }

  void _read(CompassReading reading) {
    final turn = turnTo(qiblaFrom(widget.at), from: reading.heading);
    final facing = isFacing(turn, already: _isFacing);
    if (facing && !_isFacing) unawaited(widget.buzz());
    setState(() {
      _reading = reading;
      _hasCompass = true;
      _isFacing = facing;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    final QiblaColours ring = widget.onSky
        ? (
            ink: Colors.white,
            disc: _discOnSky,
            turn: _turnOnSky,
            facing: _facingOnSky,
          )
        : (
            ink: colours.onSurface,
            disc: colours.surfaceContainerLow,
            turn: colours.tertiary,
            facing: colours.primary,
          );
    final qibla = qiblaFrom(widget.at);
    // Without a compass: a map with north at the top.
    final heading = _reading?.heading ?? 0;
    final turn = turnTo(qibla, from: heading);
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder(
      // Fades in as the painting glides up to the sky.
      tween: Tween<double>(begin: still ? 1 : 0, end: 1),
      duration: skyGlide(context),
      curve: const Interval(0.35, 1, curve: Curves.easeOut),
      builder: (context, shown, page) => Opacity(opacity: shown, child: page),
      child: LayoutBuilder(
        builder: (context, page) => CustomScrollView(
          slivers: [
            // Fills the page; scrolls when it is too short for it all.
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                child: Column(
                  children: [
                    _Heading(
                      turn: turn,
                      qibla: qibla,
                      isFacing: _isFacing,
                      hasReading: _reading != null,
                      ink: ring.ink,
                    ),
                    // In the room above the ring, so the ring stays put as a
                    // notice comes and goes.
                    Expanded(flex: 4, child: Center(child: _notice(context))),
                    QiblaRing(
                      size: math
                          .min(page.maxWidth - 48, page.maxHeight * 0.42)
                          .clamp(200, 400),
                      heading: heading,
                      turn: turn,
                      isFacing: _isFacing,
                      letters: _letters(context),
                      colours: ring,
                      letterStyle: withWeight(
                        Theme.of(context).textTheme.titleLarge,
                        FontWeight.w600,
                      ),
                    ),
                    const Spacer(flex: 7),
                    const SizedBox(height: 24),
                    _Foot(
                      place: widget.place,
                      line: _details(context, qibla),
                      ink: ring.ink,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _letters(BuildContext context) {
    final text = AppLocalizations.of(context);
    return [
      text.compassNorth,
      text.compassEast,
      text.compassSouth,
      text.compassWest,
    ];
  }

  /// What is wrong with the compass, if anything.
  QiblaNotice? _notice(BuildContext context) {
    final text = AppLocalizations.of(context);
    if (!_hasCompass) {
      return QiblaNotice(
        icon: Icons.explore_off_outlined,
        words: text.compassMissing,
        onSky: widget.onSky,
      );
    }
    if (_reading?.isWeak ?? false) {
      return QiblaNotice(
        icon: Icons.screen_rotation_outlined,
        words: localDigits(text.compassWeak, text.localeName),
        onSky: widget.onSky,
      );
    }
    if (_reading?.isDisturbed ?? false) {
      return QiblaNotice(
        icon: Icons.warning_amber_rounded,
        words: text.compassDisturbed,
        advice: text.compassDisturbedAdvice,
        onSky: widget.onSky,
      );
    }
    return null;
  }

  /// Under the place: the Qibla's direction and the distance to Makkah.
  String _details(BuildContext context, double qibla) {
    final text = AppLocalizations.of(context);
    final distance = NumberFormat.decimalPattern('en')
        .format(distanceKm(widget.at, kaaba).round());
    return localDigits(
      text.qiblaDetails('${qibla.round() % 360}', distance),
      text.localeName,
    );
  }
}

/// How far to turn (the ring shows which way), or that the user faces the
/// Qibla; before the first reading (and with no compass), its direction from
/// north.
class _Heading extends StatelessWidget {
  const _Heading({
    required this.turn,
    required this.qibla,
    required this.isFacing,
    required this.hasReading,
    required this.ink,
  });

  final double turn;
  final double qibla;
  final bool isFacing;
  final bool hasReading;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final turnWay = turn < 0 ? text.qiblaTurnLeft : text.qiblaTurnRight;
    final (small, large) = !hasReading
        ? (text.qiblaFromNorth, '${qibla.round() % 360}°')
        : isFacing
        ? (text.qiblaAhead, text.tabQibla)
        : (turnWay, '${turn.abs().round()}°');
    return MergeSemantics(
      child: Column(
        children: [
          // The way to turn is only read out. Its line stays, empty, so the
          // ring doesn't move when the words for facing the Qibla appear.
          Text(
            small == turnWay ? '' : small,
            semanticsLabel: small,
            style: theme.titleLarge?.copyWith(color: ink),
          ),
          // Shrinks rather than breaks onto two lines at the largest text
          // sizes.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              localDigits(large, text.localeName),
              style: withWeight(
                theme.displayLarge?.copyWith(
                  color: ink,
                  fontSize: 60,
                  height: 1.25,
                  fontFeatures: naturalDigits,
                ),
                FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The place the Qibla is worked out from, and a line about it.
class _Foot extends StatelessWidget {
  const _Foot({required this.place, required this.line, required this.ink});

  final String place;
  final String line;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          place,
          textAlign: TextAlign.center,
          style: withWeight(
            theme.titleMedium?.copyWith(color: ink),
            FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          line,
          textAlign: TextAlign.center,
          style: theme.bodyMedium?.copyWith(color: ink.withValues(alpha: 0.85)),
        ),
      ],
    );
  }
}
