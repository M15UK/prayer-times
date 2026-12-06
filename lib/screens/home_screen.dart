import 'dart:async';
import 'dart:developer' show log;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/adjusted_timetable.dart';
import 'package:prayer_times/data/alert_scheduler.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/calculation_settings.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/dnd_plan.dart';
import 'package:prayer_times/data/phone_notifications.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/widget_publisher.dart';
import 'package:prayer_times/l10n/app_language.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/alert_permission.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/calculation_screen.dart';
import 'package:prayer_times/screens/place_screen.dart';
import 'package:prayer_times/screens/alerts_screen.dart';
import 'package:prayer_times/screens/settings_screen.dart';
import 'package:prayer_times/screens/sky_painting.dart';
import 'package:prayer_times/screens/times_shown_sheet.dart';
import 'package:prayer_times/screens/times_tab.dart';
import 'package:prayer_times/screens/top_tabs.dart';

/// The app's main screen: three tabs at the top (Times, Alerts, Settings).
/// It loads today's times for the chosen place and keeps the alerts and
/// home-screen widgets in step with them.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.loadTimes,
    required this.place,
    required this.places,
    required this.asrMethod,
    required this.language,
    required this.alerts,
    required this.notifications,
    required this.display,
    required this.calculation,
    required this.alertSettings,
    this.publishWidgets = noWidgets,
    this.replaceDnd = noDnd,
    this.share = noShare,
    this.isFirstLaunch = false,
    this.now = DateTime.now,
  });

  /// Loads the times for a chosen place (null: automatic) at a moment.
  final Future<ResolvedTimes> Function(Place? chosen, DateTime now) loadTimes;

  /// The saved choice of place (null: automatic), and every place offered.
  final ValueNotifier<Place?> place;
  final List<Place> places;

  /// The user's choices from settings.
  final ValueNotifier<AsrMethod> asrMethod;
  final ValueNotifier<AppLanguage> language;
  final ValueNotifier<PrayerAlerts> alerts;

  /// The phone's notifications, for the prayer alerts.
  final PhoneNotifications notifications;

  /// Hands the home-screen widgets their payload (JSON).
  final Future<void> Function(String json) publishWidgets;

  /// Theme, colour, time format and times shown (the Display page).
  final DisplaySettings display;

  /// How the times are worked out (the Prayer calculation page). [loadTimes]
  /// reads it; any change loads the times again.
  final CalculationSettings calculation;

  /// Each time's alert, reminders, Snooze, Do Not Disturb and full screen.
  final AlertSettings alertSettings;

  /// Hands Android the times to switch Do Not Disturb on and off.
  final Future<void> Function(List<DndWindow> windows) replaceDnd;

  /// Opens the phone's share sheet with a message.
  final Future<void> Function(String text) share;

  /// True on the app's very first run: if there's no location then, the
  /// place list opens by itself.
  final bool isFirstLaunch;

  /// The current time. Tests pass a fixed moment.
  final DateTime Function() now;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // shortcut: loads once; if the app stays open across midnight on
  // 31 December, "Try again" loads the new year. Fix when adding refresh.
  late Future<ResolvedTimes> _times;

  /// Redraws the screen every second, for the countdown.
  late final Timer _ticker;

  /// Keeps the phone's prayer alerts in step with what this screen shows.
  late final AlertScheduler _scheduler;

  /// Keeps the home-screen widgets in step with what this screen shows.
  late final WidgetPublisher _widgets;

  /// Changes when anything that alters the times' look does.
  late final Listenable _timesLook;

  /// The timetable on screen, for Settings to name its source.
  final _shown = ValueNotifier<Timetable?>(null);

  /// Where the countdown ends and the times begin, measured on screen, so
  /// the painting fits between them whatever the phone's fonts; null until
  /// the Times tab is first drawn on a painting.
  final _marks = ValueNotifier<PaintingMarks?>(null);
  final _body = GlobalKey();
  final _countdown = GlobalKey();
  final _timesTop = GlobalKey();

  /// The open tab: Times, Alerts or Settings.
  var _tab = 0;

  /// Starts loading. Times that load go on to the alerts. The screen shows
  /// any error; it is also logged, so an unexpected one is never invisible
  /// (and never counts as "unhandled" in the moment before the screen
  /// listens).
  Future<ResolvedTimes> _load() {
    _shown.value = null; // until the new times arrive
    final times = widget.loadTimes(widget.place.value, widget.now());
    unawaited(
      times.then<void>(
        // Only the newest load: an older, slower one (e.g. before a minute
        // change) must never reach the alerts and widgets after it.
        (loaded) => identical(times, _times) ? _afterLoad(loaded) : null,
        onError: (Object error, StackTrace stack) =>
            log('Loading prayer times failed', error: error, stackTrace: stack),
      ),
    );
    return times;
  }

  /// Updates the widgets, asks for alert permission the first time, then
  /// plans the alerts.
  Future<void> _afterLoad(ResolvedTimes times) async {
    if (!mounted) return;
    // Before the permission question, which can take a while to answer.
    _shown.value = times.timetable;
    _widgets.timesLoaded(times);
    if (widget.alerts.value == PrayerAlerts.askFirst) {
      await turnOnAlerts(
        context,
        notifications: widget.notifications,
        alerts: widget.alerts,
      );
    }
    if (mounted) _scheduler.timesLoaded(times);
  }

  /// Back at the front: plans the alerts and widgets again, so they never
  /// run out while the app sits in the background, and the alerts pick up
  /// any change to exact timing.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _scheduler.replan();
    _widgets.republish();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduler = AlertScheduler(
      asr: widget.asrMethod,
      alerts: widget.alerts,
      clock: widget.display.clock,
      settings: widget.alertSettings,
      replaceAll: widget.notifications.replaceAll,
      replaceDnd: widget.replaceDnd,
      now: widget.now,
    );
    _widgets = WidgetPublisher(
      asr: widget.asrMethod,
      display: widget.display,
      publish: widget.publishWidgets,
      now: widget.now,
    );
    _timesLook = Listenable.merge([
      widget.asrMethod,
      widget.display.clock,
      widget.display.hiddenTimes,
      widget.display.hiddenExtras,
    ]);
    _times = _load();
    widget.calculation.changes.addListener(_reload);
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
    if (widget.isFirstLaunch) {
      // First run and no location: go straight to the place list.
      unawaited(
        _times.then<void>(
          // It worked: save "automatic" (a SavedPlace saves on every set),
          // so later launches aren't treated as the first.
          (_) => widget.place.value = widget.place.value,
          onError: (Object error) {
            if (error is LocationUnavailable && mounted) {
              unawaited(_openPlaces());
            }
          },
        ),
      );
    }
  }

  /// Runs when the language changes too: the alerts follow the screen's.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final text = AppLocalizations.of(context);
    _scheduler.textChanged(text);
    _widgets.textChanged(text);
    // The widgets read the phone's 12/24-hour setting themselves.
    _scheduler.phoneClockChanged(MediaQuery.alwaysUse24HourFormatOf(context));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.calculation.changes.removeListener(_reload);
    _ticker.cancel();
    _scheduler.dispose();
    _widgets.dispose();
    _shown.dispose();
    _marks.dispose();
    super.dispose();
  }

  void _reload() {
    // A block body, not `() => _times = ...`: an arrow would return the
    // Future, and setState rejects callbacks that return a Future.
    setState(() {
      _times = _load();
    });
  }

  Future<void> _openPlaces() async {
    final chosen = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PlaceScreen(place: widget.place, places: widget.places),
      ),
    );
    if (chosen == true && mounted) _reload();
  }

  void _openCalculation() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CalculationScreen(
        calculation: widget.calculation,
        asrMethod: widget.asrMethod,
      ),
    ),
  );

  /// 12- or 24-hour times, as chosen on the Display page or by the phone.
  bool _is24Hour(BuildContext context) => widget.display.clock.value.resolve(
    phoneIs24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
  );

  /// Today's start times on screen, for the Alerts tab's cards (none until
  /// the times load).
  Map<Prayer, String> _todayStarts() {
    final timetable = _shown.value;
    if (timetable == null) return const {};
    final today = dateIn(tz.getLocation(timetable.timeZone), widget.now());
    final day = timetable.days[today];
    return {
      for (final prayer in Prayer.values)
        prayer: ?day?.startOf(prayer, widget.asrMethod.value),
    };
  }

  /// What to show while loading, with times, or with a message instead.
  Widget _content(BuildContext context, AsyncSnapshot<ResolvedTimes> loaded) {
    final text = AppLocalizations.of(context);
    return switch (loaded) {
      AsyncSnapshot(connectionState: ConnectionState.waiting) => Center(
        child: CircularProgressIndicator(
          semanticsLabel:
              text.loadingTimes, // finding a location can take a while
        ),
      ),
      // Redraws whenever the Asr, time format or shown times change (and
      // every second).
      AsyncSnapshot(:final data?) => ListenableBuilder(
        listenable: _timesLook,
        builder: (context, _) => TimesTab(
          times: data,
          automatic: widget.place.value == null,
          now: widget.now(),
          asr: widget.asrMethod.value,
          is24Hour: _is24Hour(context),
          hidden: widget.display.hiddenTimes.value,
          hiddenExtras: widget.display.hiddenExtras.value,
          onRetry: _reload,
          onChangePlace: _openPlaces,
          onChooseTimes: () => showTimesShownSheet(context, widget.display),
          countdownKey: _countdown,
          timesKey: _timesTop,
        ),
      ),
      AsyncSnapshot(error: LocationUnavailable()) => TimesNotice(
        message: text.locationUnavailable,
        action: text.choosePlace,
        onPressed: _openPlaces,
      ),
      AsyncSnapshot(error: CalculationUnavailable()) => TimesNotice(
        message: text.calculationUnavailable,
        action: text.choosePlace,
        onPressed: _openPlaces,
        // The user's own calculation settings can cause it too.
        otherAction: text.prayerCalculation,
        onOther: _openCalculation,
      ),
      AsyncSnapshot(error: TimesOutOfOrder()) => TimesNotice(
        message: text.timesOutOfOrder,
        action: text.prayerCalculation,
        onPressed: _openCalculation,
      ),
      _ => TimesNotice(
        message: text.loadFailed,
        action: text.retry,
        onPressed: _reload,
      ),
    };
  }

  /// Reads where the countdown ends and the times begin, as if the Times
  /// tab were not scrolled, for the painting behind them.
  void _measure() {
    final body = _body.currentContext?.findRenderObject();
    final countdown = _countdown.currentContext;
    final times = _timesTop.currentContext;
    if (!mounted || body is! RenderBox) return;
    if (countdown == null || times == null) {
      // No countdown (after the timetable's last prayer): estimate instead.
      _marks.value = null;
      return;
    }
    final scrolled = Scrollable.maybeOf(countdown)?.position.pixels ?? 0;
    double? edge(BuildContext context, {required bool bottom}) =>
        switch (context.findRenderObject()) {
          final RenderBox box when box.hasSize =>
            (box
                        .localToGlobal(
                          Offset(0, bottom ? box.size.height : 0),
                          ancestor: body,
                        )
                        .dy +
                    scrolled)
                .roundToDouble(),
          _ => null,
        };
    final foot = edge(countdown, bottom: true);
    final top = edge(times, bottom: false);
    if (foot == null || top == null) return;
    final marks = (countdownFoot: foot, timesTop: top);
    if (marks != _marks.value) _marks.value = marks;
  }

  /// Sky for the times on screen right now: this part of the day's colour,
  /// and the style's painting, if it has one. Null in the other styles, while
  /// loading, or when the timetable lacks today.
  ({Color field, Painting? picture})? _sky(BuildContext context) {
    final sky = Theme.of(context).extension<SkyColours>();
    final timetable = _shown.value;
    if (sky == null || timetable == null) return null;
    final now = widget.now();
    final today = dateIn(tz.getLocation(timetable.timeZone), now);
    if (!timetable.days.containsKey(today)) return null;
    final part = prayerAt(timetable, today, now, asr: widget.asrMethod.value);
    return (field: sky.at(part), picture: sky.painting);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // On Sky's Times tab the sky runs up behind the tabs and the status bar.
    return ListenableBuilder(
      // The sky takes its colour as soon as the times arrive, not at the
      // next tick.
      listenable: _shown,
      builder: (context, _) {
        final sky = _tab == 0 ? _sky(context) : null;
        final field = sky?.field;
        final picture = sky?.picture;
        // Measured once drawn, and again as the countdown ticks.
        if (picture != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
        }
        return AnnotatedRegion<SystemUiOverlayStyle>(
          // Light status bar icons on the sky or a dark ground.
          value: field != null || theme.brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: picture == null ? null : Colors.black,
            body: Stack(
              key: _body,
              children: [
                // The style's painting, behind everything.
                if (picture != null)
                  Positioned.fill(
                    // Drawn once, not again at each tick of the countdown.
                    child: RepaintBoundary(
                      child: ValueListenableBuilder(
                        valueListenable: _marks,
                        builder: (context, marks, _) =>
                            SkyPainting(painting: picture, marks: marks),
                      ),
                    ),
                  ),
                Column(
                  children: [
                    AnimatedContainer(
                      duration: skyFade(context),
                      // On the Times tab, the countdown's band runs up behind
                      // the tabs in every style (or the painting shows through).
                      color: picture != null
                          ? Colors.transparent
                          : field ??
                                (_tab == 0
                                    ? theme.colorScheme.surfaceContainerLow
                                    : theme.colorScheme.surface),
                      child: SafeArea(
                        bottom: false,
                        child: TopTabs(
                          tabs: [
                            (icon: Icons.schedule, name: text.tabTimes),
                            (
                              icon: Icons.notifications_none,
                              name: text.tabAlerts,
                            ),
                            (
                              icon: Icons.settings_outlined,
                              name: text.settings,
                            ),
                          ],
                          selected: _tab,
                          onSelected: (tab) => setState(() => _tab = tab),
                          field: field,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SafeArea(
                        top: false,
                        child: IndexedStack(
                          index: _tab,
                          children: [
                            FutureBuilder(future: _times, builder: _content),
                            AlertsScreen(
                              settings: widget.alertSettings,
                              alerts: widget.alerts,
                              notifications: widget.notifications,
                              times: _todayStarts(),
                              is24Hour: _is24Hour(context),
                            ),
                            SettingsScreen(
                              language: widget.language,
                              asrMethod: widget.asrMethod,
                              display: widget.display,
                              calculation: widget.calculation,
                              onChangePlace: _openPlaces,
                              // shortcut: Android only until the iOS polish step.
                              onShare:
                                  defaultTargetPlatform ==
                                      TargetPlatform.android
                                  ? () => widget.share(text.shareMessage)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// For tests and phones without Do Not Disturb control: does nothing.
Future<void> noDnd(List<DndWindow> windows) async {}

/// For tests and phones that cannot share: does nothing.
Future<void> noShare(String text) async {}
