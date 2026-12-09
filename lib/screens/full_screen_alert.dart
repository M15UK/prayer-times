import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prayer_times/data/alert_channel.dart';
import 'package:prayer_times/data/alert_payload.dart';
import 'package:prayer_times/data/phone_notifications.dart';
import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/alert_sky.dart';
import 'package:prayer_times/screens/clock_text.dart';

/// How long the page stays open before it closes itself, as its notification
/// goes quiet (LOUD_MS in alerts/AlertPlan.kt).
const alertPageLifetime = Duration(minutes: 1);

/// A strong ease-out: quick to answer, soft to land.
const _easeOut = Cubic(0.23, 1, 0.32, 1);

/// The page a full-screen prayer alert opens, over the lock screen: the
/// prayer on its sky, Stop and Snooze. It closes itself after
/// [alertPageLifetime]. On a locked phone, closing it closes the app too, so
/// the rest of the app is never left open there.
Route<void> fullScreenAlertRoute(
  OpenedAlert alert, {
  required PhoneNotifications notifications,
  Future<bool> Function() isLocked = isPhoneLocked,
  Future<void> Function() closeApp = SystemNavigator.pop,
}) => PageRouteBuilder(
  fullscreenDialog: true,
  // Leaving is quicker than arriving.
  transitionDuration: const Duration(milliseconds: 300),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  pageBuilder: (_, _, _) => _FullScreenAlert(
    alert: alert,
    notifications: notifications,
    isLocked: isLocked,
    closeApp: closeApp,
  ),
  transitionsBuilder: (_, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);

class _FullScreenAlert extends StatefulWidget {
  const _FullScreenAlert({
    required this.alert,
    required this.notifications,
    required this.isLocked,
    required this.closeApp,
  });

  final OpenedAlert alert;
  final PhoneNotifications notifications;
  final Future<bool> Function() isLocked;
  final Future<void> Function() closeApp;

  @override
  State<_FullScreenAlert> createState() => _FullScreenAlertState();
}

class _FullScreenAlertState extends State<_FullScreenAlert>
    with TickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final _minute = AnimationController(
    vsync: this,
    duration: alertPageLifetime,
  );
  late final Timer _lifetime;
  var _started = false;
  var _closing = false;

  @override
  void initState() {
    super.initState();
    _lifetime = Timer(alertPageLifetime, _close);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // With animations off, everything is simply there and the line stays.
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
      _minute.forward();
    }
  }

  @override
  void dispose() {
    _lifetime.cancel();
    _entrance.dispose();
    _minute.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    _lifetime.cancel();
    if (await widget.isLocked()) return widget.closeApp();
    if (mounted) Navigator.of(context).pop();
  }

  /// Takes the alert away (stopping its sound), then closes.
  Future<void> _stop() =>
      _thenClose(() => widget.notifications.cancel(widget.alert.id));

  /// Brings the alert back later, takes this one away, then closes.
  Future<void> _snooze() => _thenClose(() async {
    final payload = widget.alert.payload;
    await widget.notifications.schedule(
      snoozedAlert(payload, id: widget.alert.id, now: DateTime.now()),
      (
        snoozeMinutes: payload.snoozeMinutes,
        fullScreen: payload.overLockScreen,
        labels: payload.labels,
      ),
    );
    await widget.notifications.cancel(widget.alert.id);
  });

  /// Does [action], then closes whatever happened: a page left open over
  /// the lock screen would break the one-minute promise.
  Future<void> _thenClose(Future<void> Function() action) async {
    try {
      await action();
    } on PlatformException catch (error, stack) {
      log('A prayer alert button failed', error: error, stackTrace: stack);
    }
    await _close();
  }

  @override
  Widget build(BuildContext context) {
    final payload = widget.alert.payload;
    final prayer =
        Prayer.values.elementAtOrNull(prayerSlotOf(widget.alert.id)) ??
        Prayer.dhuhr;
    final sky = skyOf(prayer, Theme.of(context).brightness);
    // The name in calligraphy is always Arabic; in Arabic it is the title.
    final name = prayerName(lookupAppLocalizations(const Locale('ar')), prayer);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const white = Colors.white;
    final still = MediaQuery.disableAnimationsOf(context);

    Widget rise(int order, Widget child) =>
        _Rise(entrance: _entrance, order: order, child: child);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // The phone's back button closes it the same way.
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _close();
        },
        child: Scaffold(
          backgroundColor: sky.ground.last,
          body: LayoutBuilder(
            builder: (context, box) {
              final horizon = box.maxHeight * horizonAt;
              return Stack(
                children: [
                  Positioned.fill(child: AlertSkyBackground(sky: sky)),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: horizon,
                    child: SafeArea(
                      bottom: false,
                      // Shrinks as one piece when the sky is too short for it,
                      // as on a small phone or one turned sideways.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          width: box.maxWidth,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              rise(
                                0,
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    name,
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                      fontFeatures: _calligraphyFeatures(name),
                                      fontFamily: 'ArefRuqaa',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 112,
                                      height: 1.25,
                                      color: white,
                                      shadows: [
                                        Shadow(
                                          color: Color(0x40000000),
                                          blurRadius: 24,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Room for the letters that reach down, like ظ.
                              const SizedBox(height: 14),
                              if (payload.title != name)
                                rise(
                                  1,
                                  Text(
                                    payload.title.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      // Spacing breaks joined Arabic letters.
                                      letterSpacing: rtl ? 0 : 3.5,
                                      color: white.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              rise(
                                1,
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: ClockText(
                                    // The name already says the time of day.
                                    _withoutAmPm(payload.time),
                                    style: const TextStyle(
                                      fontSize: 88,
                                      fontWeight: FontWeight.w200,
                                      height: 1.1,
                                      color: white,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              rise(
                                2,
                                Text(
                                  payload.detail,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: white.withValues(alpha: 0.88),
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: horizon - 1.5,
                    left: 0,
                    right: 0,
                    child: _MinuteLine(left: ReverseAnimation(_minute)),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      minimum: const EdgeInsets.only(bottom: 40),
                      child: rise(
                        3,
                        Row(
                          children: [
                            Expanded(
                              child: _AlertButton(
                                label: payload.labels.snooze,
                                onPressed: _snooze,
                                still: still,
                                filled: false,
                                ink: white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _AlertButton(
                                label: payload.labels.stop,
                                onPressed: _stop,
                                still: still,
                                filled: true,
                                ink: sky.colours.first,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// [time] without its AM or PM (ص or م), in any language: "2:17 PM" is
/// "2:17"; a 24-hour time is unchanged.
String _withoutAmPm(String time) => time.replaceFirst(RegExp(r'\s+\D+$'), '');

/// The font features [name] is drawn with: Aref Ruqaa's usual end-of-word ق
/// has no dots, so a name ending in ق takes the font's alternate ق
/// (justification alternates), which is whole, with its tail and both dots
/// (as alerts/AlertPlan.kt does for the notification).
List<FontFeature>? _calligraphyFeatures(String name) =>
    name.endsWith('ق') ? const [FontFeature('jalt')] : null;

/// [child] rising 8 px into place as it fades in, [order] steps after the
/// first (about 50 ms each), so the page arrives one piece at a time.
class _Rise extends StatelessWidget {
  const _Rise({
    required this.entrance,
    required this.order,
    required this.child,
  });

  final Animation<double> entrance;
  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = order * 0.11;
    final shown = CurvedAnimation(
      parent: entrance,
      curve: Interval(start, start + 0.67, curve: _easeOut),
    );
    return AnimatedBuilder(
      animation: shown,
      builder: (_, child) => Opacity(
        opacity: shown.value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - shown.value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// The glowing line on the horizon: the page's minute, shrinking steadily to
/// the middle. [left] runs from 1 to 0.
class _MinuteLine extends StatelessWidget {
  const _MinuteLine({required this.left});

  final Animation<double> left;

  @override
  Widget build(BuildContext context) => Center(
    child: AnimatedBuilder(
      animation: left,
      builder: (_, _) => FractionallySizedBox(
        widthFactor: 0.76 * left.value,
        child: Container(
          height: 3,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(2),
            boxShadow: const [
              BoxShadow(color: Color(0xB3FFDCBE), blurRadius: 12),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One of the page's two buttons: white for Stop, a light glass for Snooze.
/// It shrinks a little while pressed, so the tap is felt.
class _AlertButton extends StatefulWidget {
  const _AlertButton({
    required this.label,
    required this.onPressed,
    required this.still,
    required this.filled,
    required this.ink,
  });

  final String label;
  final VoidCallback onPressed;
  final bool still;
  final bool filled;

  /// The words' colour.
  final Color ink;

  @override
  State<_AlertButton> createState() => _AlertButtonState();
}

class _AlertButtonState extends State<_AlertButton> {
  var _pressed = false;

  void _press(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _press(true),
    onPointerUp: (_) => _press(false),
    onPointerCancel: (_) => _press(false),
    child: AnimatedScale(
      scale: _pressed ? 0.97 : 1,
      duration: widget.still
          ? Duration.zero
          : const Duration(milliseconds: 120),
      curve: _easeOut,
      child: FilledButton(
        onPressed: widget.onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(60),
          shape: const StadiumBorder(),
          backgroundColor: widget.filled
              ? Colors.white
              : Colors.white.withValues(alpha: 0.14),
          foregroundColor: widget.ink,
          side: widget.filled
              ? null
              : BorderSide(color: Colors.white.withValues(alpha: 0.24)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
        ),
        child: Text(widget.label),
      ),
    ),
  );
}
