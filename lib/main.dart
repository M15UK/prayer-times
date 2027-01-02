import 'dart:convert';
import 'dart:developer' show log;
import 'dart:io';

import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/app_update.dart';
import 'package:prayer_times/data/alert_channel.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/calculation_settings.dart';
import 'package:prayer_times/data/compass.dart';
import 'package:prayer_times/data/device_location.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/dnd_plan.dart';
import 'package:prayer_times/data/phone_notifications.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/saved_place.dart';
import 'package:prayer_times/data/saved_setting.dart';
import 'package:prayer_times/data/share_channel.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/timetable_repository.dart';
import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/data/widget_publisher.dart';
import 'package:prayer_times/l10n/app_language.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/full_screen_alert.dart';
import 'package:prayer_times/screens/home_screen.dart';
import 'package:prayer_times/screens/update_reminder.dart';
import 'package:prayer_times/screens/widget_editor.dart';

Future<void> main() async {
  // Plugins (like the storage folder lookup) need Flutter started first.
  WidgetsFlutterBinding.ensureInitialized();
  // The font's licence must travel with it: list it with the others.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Readex Pro',
    ], await rootBundle.loadString('assets/fonts/readex_pro/OFL.txt'));
  });
  // Time zone rules (clock changes) for every place, past and future.
  tzdata.initializeTimeZones();
  // The app's private folder, kept until the app is uninstalled.
  final supportDir = await getApplicationSupportDirectory();
  final repository = TimetableRepository(
    cacheDir: Directory('${supportDir.path}/timetables'),
    builtIn: _builtInTimetable,
  );
  // The Saudi city list is built into the app, so choosing works offline.
  final places = parsePlaces(
    jsonDecode(await rootBundle.loadString('api/v1/saudi/cities.json')),
  );
  final storage = await SharedPreferences.getInstance();
  final place = SavedPlace(storage, places: places);
  final calculation = CalculationSettings.saved(storage);
  final notifications = PhoneNotifications();
  // A prayer alert opened over the lock screen shows only its own page.
  void showAlert(OpenedAlert alert) => _navigator.currentState?.push(
    fullScreenAlertRoute(alert, notifications: notifications),
  );
  OpenedAlert? openedWith;
  try {
    await notifications.start(onOpen: showAlert);
    // Only while locked: a later relaunch can still carry an old alert.
    if (await isPhoneLocked()) openedWith = await notifications.openedFrom();
  } on PlatformException catch (error, stack) {
    // The prayer times matter more than the alerts: open the app anyway.
    log('Starting notifications failed', error: error, stackTrace: stack);
  }
  runApp(
    PrayerTimesApp(
      loadTimes: (chosen, now) => loadPlaceTimes(
        chosen: chosen,
        now: now,
        places: places,
        repository: repository,
        locate: approximatePosition,
        timeZoneName: phoneTimeZoneName,
        calculation: calculation.current, // as chosen at this moment
      ),
      place: place,
      places: places,
      isFirstLaunch: place.isFirstLaunch,
      asrMethod: SavedSetting(
        storage,
        key: 'asrMethod',
        values: AsrMethod.values,
        fallback: AsrMethod.standard,
      ),
      language: _savedLanguage(storage),
      alerts: SavedSetting(
        storage,
        key: 'prayerAlerts',
        values: PrayerAlerts.values,
        fallback: PrayerAlerts.askFirst,
      ),
      notifications: notifications,
      publishWidgets: publishToAndroidWidgets,
      widgetTools: defaultTargetPlatform == TargetPlatform.android
          ? androidWidgetTools
          : null,
      display: DisplaySettings.saved(storage),
      calculation: calculation,
      alertSettings: AlertSettings.saved(storage),
      replaceDnd: replaceDndWindows,
      share: shareText,
      compass: phoneCompass,
      buzz: buzzPhone,
      updates: UpdateCheck(storage),
      navigatorKey: _navigator,
      openedWith: openedWith,
    ),
  );
}

/// The official timetable the app was built with for [place]: every Saudi city
/// has one (pubspec.yaml), London's changes too often.
Future<String?> _builtInTimetable(String place, int year) async {
  try {
    return await rootBundle.loadString(
      'api/v1/$place/$year.json',
      cache: false,
    );
  } on FlutterError {
    return null; // Not among the app's files: another place, or a later year.
  }
}

SavedSetting<AppLanguage> _savedLanguage(SharedPreferences storage) =>
    SavedSetting(
      storage,
      key: 'language',
      values: AppLanguage.values,
      fallback: AppLanguage.phone,
    );

/// Opened from the home screen for one of its widgets, instead of the app
/// (WidgetSettingsActivity.kt): [args] are Android's number for the widget,
/// which one it is, and how it is set up.
@pragma('vm:entry-point')
Future<void> widgetSettings(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await SharedPreferences.getInstance();
  if (args case [final id, final name, final setup]) {
    final widget = HomeWidget.values.firstWhere((widget) => widget.id == name);
    runApp(
      WidgetSettingsApp(
        id: int.parse(id),
        widget: widget,
        setup: readSetup(setup, widget),
        tools: androidWidgetTools,
        display: DisplaySettings.saved(storage),
        locale: _savedLanguage(storage).value.locale,
      ),
    );
  }
}

/// One widget's settings on their own, in the app's look and language.
class WidgetSettingsApp extends StatelessWidget {
  const WidgetSettingsApp({
    super.key,
    required this.id,
    required this.widget,
    required this.setup,
    required this.tools,
    required this.display,
    required this.locale,
  });

  final int id;
  final HomeWidget widget;
  final WidgetSetup setup;
  final WidgetTools tools;
  final DisplaySettings display;
  final Locale? locale;

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context).widgets,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: appTheme(display.colour.value, Brightness.light),
    darkTheme: appTheme(display.colour.value, Brightness.dark),
    themeMode: display.themeMode.value,
    builder: _withPhonesBoldText,
    home: WidgetEditor(
      widget: widget,
      setup: setup,
      onChanged: (setup) => tools.save(id, setup),
      tools: tools,
      onClose: SystemNavigator.pop,
    ),
  );
}

/// The phone's Bold Text setting reaches the Arabic font too.
Widget _withPhonesBoldText(BuildContext context, Widget? child) =>
    MediaQuery.boldTextOf(context)
    ? Theme(data: withBoldText(Theme.of(context)), child: child!)
    : child!;

/// The app's page stack, so an alert can open its page from outside.
final _navigator = GlobalKey<NavigatorState>();

class PrayerTimesApp extends StatelessWidget {
  const PrayerTimesApp({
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
    this.widgetTools,
    this.replaceDnd = noDnd,
    this.share = noShare,
    this.compass = noCompass,
    this.buzz = noBuzz,
    this.updates,
    this.isFirstLaunch = false,
    this.navigatorKey,
    this.openedWith,
  });

  /// Loads the times for a chosen place (null: automatic) at a moment.
  final Future<ResolvedTimes> Function(Place? chosen, DateTime now) loadTimes;

  /// The saved choice of place, and every place offered.
  final ValueNotifier<Place?> place;
  final List<Place> places;

  /// The user's choices, shared by the main and settings screens.
  final ValueNotifier<AsrMethod> asrMethod;
  final ValueNotifier<AppLanguage> language;
  final ValueNotifier<PrayerAlerts> alerts;

  /// The phone's notifications, for the prayer alerts.
  final PhoneNotifications notifications;

  /// Hands the home-screen widgets their payload (JSON).
  final Future<void> Function(String json) publishWidgets;

  /// The phone's drawing and adding of widgets, for Settings (null: none).
  final WidgetTools? widgetTools;

  /// True on the app's very first run.
  final bool isFirstLaunch;

  /// Theme, colour, time format and times shown (the Display page).
  final DisplaySettings display;

  /// How the times are worked out (the Prayer calculation page).
  final CalculationSettings calculation;

  /// Each time's alert, reminders, Snooze, Do Not Disturb and full screen.
  final AlertSettings alertSettings;

  /// Hands Android the times to switch Do Not Disturb on and off.
  final Future<void> Function(List<DndWindow> windows) replaceDnd;

  /// Opens the phone's share sheet with a message.
  final Future<void> Function(String text) share;

  /// The phone's compass at a place, and one short buzz, for the Qibla tab.
  final Stream<CompassReading> Function(GeoPoint at) compass;
  final Future<void> Function() buzz;

  /// Looks for a newer version of the app; null never does.
  final UpdateCheck? updates;

  /// The app's page stack, for alerts that open their own page.
  final GlobalKey<NavigatorState>? navigatorKey;

  /// The prayer alert that started the app over the lock screen, if any.
  final OpenedAlert? openedWith;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      // The whole app redraws the moment the language, theme or colour
      // is chosen.
      listenable: Listenable.merge([
        language,
        display.themeMode,
        display.colour,
      ]),
      builder: (context, _) => MaterialApp(
        navigatorKey: navigatorKey,
        // The title is translated, so it is built once the language is
        // known.
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        // null follows the phone's language. Arabic also flips the layout
        // to right-to-left automatically.
        locale: language.value.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: appTheme(display.colour.value, Brightness.light),
        darkTheme: appTheme(display.colour.value, Brightness.dark),
        // System: the phone's own light/dark setting picks between them.
        themeMode: display.themeMode.value,
        builder: _withPhonesBoldText,
        // Started by a full-screen alert: its page on top from the first
        // frame, so the home screen is never shown over the lock screen.
        // (Flutter takes either a home page or a list of first pages.)
        home: openedWith == null ? _home() : null,
        onGenerateRoute: (_) =>
            MaterialPageRoute<void>(builder: (_) => _home()),
        onGenerateInitialRoutes: switch (openedWith) {
          final opened? => (_) => [
            MaterialPageRoute<void>(builder: (_) => _home()),
            fullScreenAlertRoute(opened, notifications: notifications),
          ],
          null => null,
        },
      ),
    );
  }

  Widget _home() => switch (updates) {
    final updates? => UpdateReminder(
      check: updates,
      openDownload: openDownload,
      child: _homeScreen(),
    ),
    null => _homeScreen(),
  };

  Widget _homeScreen() => HomeScreen(
    loadTimes: loadTimes,
    place: place,
    places: places,
    isFirstLaunch: isFirstLaunch,
    asrMethod: asrMethod,
    language: language,
    alerts: alerts,
    notifications: notifications,
    publishWidgets: publishWidgets,
    widgetTools: widgetTools,
    display: display,
    calculation: calculation,
    alertSettings: alertSettings,
    replaceDnd: replaceDnd,
    share: share,
    compass: compass,
    buzz: buzz,
  );
}
