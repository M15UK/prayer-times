import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/adjusted_timetable.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/calculation_settings.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/compass.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/saved_place.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/widget_publisher.dart';
import 'package:prayer_times/l10n/app_language.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/clock_text.dart';
import 'package:prayer_times/screens/home_screen.dart';
import 'package:prayer_times/screens/next_prayer_card.dart';
import 'package:prayer_times/screens/qibla_ring.dart';
import 'package:prayer_times/screens/qibla_tab.dart';
import 'package:prayer_times/screens/schedule_list.dart';
import 'package:prayer_times/screens/sky_painting.dart';
import 'package:prayer_times/screens/top_tabs.dart';

import '../unit/data/sample_places.dart';
import '../unit/data/sample_timetable.dart';
import 'fake_notifications.dart';

/// 12:09 London time on 25 October 2026 (London is on GMT that day).
final lunchtime = DateTime.utc(2026, 10, 25, 12, 9);

/// A loader that shows [timetable] for whichever place is chosen, or for
/// [place] in automatic mode (null: the user's own spot).
Future<ResolvedTimes> Function(Place?, DateTime) showing(
  Timetable timetable, {
  Place? place = london,
}) =>
    (chosen, _) async =>
        (timetable: timetable, place: chosen ?? place, at: london.point);

/// Shows the home screen. [loadTimes] stands in for the internet and the
/// phone's location; by default it shows London's sample timetable.
Future<void> pumpHome(
  WidgetTester tester, {
  Future<ResolvedTimes> Function(Place? chosen, DateTime now)? loadTimes,
  ValueNotifier<Place?>? place,
  bool isFirstLaunch = false,
  AsrMethod asr = AsrMethod.standard,
  PrayerAlerts alerts = PrayerAlerts.on,
  FakeNotifications? notifications,
  Future<void> Function(String json) publishWidgets = noWidgets,
  Stream<CompassReading> Function(GeoPoint at) compass = noCompass,
  Future<void> Function() buzz = noBuzz,
  DisplaySettings? display,
  CalculationSettings? calculation,
  AlertSettings? alertSettings,
  bool phoneIs24Hour = true,
  DateTime? now,
  DateTime Function()? clock, // for a time that moves on during the test
  Locale locale = const Locale('en'),
  ThemeData? theme,
  // A tall, phone-like screen, so the whole page is built without scrolling.
  Size screen = const Size(800, 1600),
  double statusBar = 0,
}) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(top: statusBar);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    // The phone's 12/24-hour setting, as the screens read it. (The test
    // phone's own switch isn't passed on to a screen that already exists.)
    MediaQuery(
      data: MediaQueryData.fromView(tester.view)
          .copyWith(alwaysUse24HourFormat: phoneIs24Hour),
      child: MaterialApp(
        theme: theme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomeScreen(
          loadTimes: loadTimes ?? showing(sampleTimetable()),
          place: place ?? ValueNotifier(london),
          places: samplePlaces,
          isFirstLaunch: isFirstLaunch,
          asrMethod: ValueNotifier(asr),
          language: ValueNotifier(AppLanguage.phone),
          alerts: ValueNotifier(alerts),
          notifications: notifications ?? FakeNotifications(),
          publishWidgets: publishWidgets,
          compass: compass,
          buzz: buzz,
          display: display ?? DisplaySettings(),
          calculation: calculation ?? CalculationSettings(),
          alertSettings: alertSettings ?? AlertSettings(),
          now: clock ?? () => now ?? lunchtime,
        ),
      ),
    ),
  );
  // One frame to start loading, one to show the result.
  await tester.pump();
  await tester.pump();
}

/// A row of today's times list showing [text], e.g. "05:04" in Fajr's
/// "05:04–06:39" (the worked-out times can repeat a time, e.g. Suhoor ends
/// at Fajr).
Finder inTable(String text) => find.descendant(
  of: find.byType(ScheduleList),
  matching: find.byWidgetPredicate(
    (widget) => switch (widget) {
      TimeRange(:final label) ||
      AlignedTime(:final label) => label.contains(text),
      Text(:final data?) => data.contains(text),
      Text(:final textSpan?) => textSpan.toPlainText().contains(text),
      _ => false,
    },
  ),
);

/// Lets a page transition finish. (pumpAndSettle would wait forever: the
/// countdown ticks every second, so the screen never settles.)
Future<void> finishTransition(WidgetTester tester) async {
  await tester.pump(); // starts the transition
  await tester.pump(const Duration(seconds: 1)); // jumps to its end
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets("shows today's times from start to end, the dates, the next "
      'prayer with its countdown, and the source under the place', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text('London'), findsOneWidget); // the place card
    expect(
      find.textContaining('London Unified Prayer Timetable'),
      findsOneWidget,
    );
    expect(inTable('05:04'), findsOneWidget); // Fajr until sunrise
    expect(inTable('19:30'), findsOneWidget); // Isha jama'ah
    expect(inTable('14:17'), findsOneWidget); // Standard Asr
    expect(find.textContaining('14:57'), findsNothing); // Hanafi by choice
    expect(find.byType(NextPrayerCard), findsOneWidget);
    expect(find.text('2:08:00'), findsOneWidget);
    expect(
      find.text('Sun 25 Oct · 14 Jumada al-Ula'),
      findsOneWidget, // both dates on one line
    );
  });

  group('the styles', () {
    testWidgets('the open tab takes the colour of the sky at the prayer whose '
        'time it is', (tester) async {
      final theme = appTheme(AppColour.valley, Brightness.light);
      await pumpHome(tester, theme: theme); // 12:09: Dhuhr's time

      expect(
        tester.widget<TopTabs>(find.byType(TopTabs)).field,
        theme.extension<SkyColours>()!.at(Prayer.dhuhr),
      );
    });

    testWidgets('the other tabs leave the sky behind', (tester) async {
      await pumpHome(
        tester,
        theme: appTheme(AppColour.valley, Brightness.light),
      );

      await tester.tap(find.byTooltip('Alerts'));
      await tester.pump();

      expect(tester.widget<TopTabs>(find.byType(TopTabs)).field, isNull);
    });

    testWidgets('on Valley, the Times tab sits on the valley painting all '
        'day, with light words', (tester) async {
      await pumpHome(
        tester,
        theme: appTheme(AppColour.valley, Brightness.light),
      ); // lunchtime: Dhuhr
      final picture = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            // Decoded at screen size: the file sits inside a resize step.
            switch (widget.image) {
                  ResizeImage(:final imageProvider) => imageProvider,
                  final image => image,
                } ==
                AssetImage(valleyPainting.asset),
      );

      expect(picture, findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(ScheduleList))).brightness,
        Brightness.dark,
      );
    });

    for (final (style, painting, what) in [
      (AppColour.valley, valleyPainting, 'town'),
      (AppColour.riyadh, riyadhPainting, 'skyline and palaces'),
      (AppColour.alGhat, alGhatPainting, 'escarpment and palms'),
      (AppColour.alGhatRoad, alGhatRoadPainting, 'ridge and bridge'),
    ]) {
      testWidgets("on ${style.name}, your phone shows the painting's whole "
          '$what under the countdown, clear of the times', (tester) async {
        await pumpHome(
          tester,
          theme: appTheme(style, Brightness.light),
          // The front screen of a Galaxy Fold, in logical pixels.
          screen: const Size(411, 960),
          statusBar: 39,
        );
        final picture = tester.getRect(find.byKey(paintingKey));
        final top = picture.top + painting.subjectTop * picture.height;
        final bottom = picture.top + painting.subjectBottom * picture.height;
        final countdown = tester.getRect(
          find.descendant(
            of: find.byType(NextPrayerCard),
            matching: find.byType(ClockText),
          ),
        );
        final placeName = tester.getRect(
          find
              .descendant(
                of: find.byType(ListTile).first,
                matching: find.byType(Text),
              )
              .first,
        );

        expect(top, greaterThan(countdown.bottom));
        expect(bottom, lessThan(placeName.top));
        if (style == AppColour.valley) {
          // The town a little under the countdown, not far down the page.
          expect(top - countdown.bottom, inInclusiveRange(50, 80));
        }
      });
    }

    testWidgets('every style lays out the times the same, straight on the '
        'page: only the background and the countdown change', (tester) async {
      for (final colour in AppColour.values) {
        // A fresh app each time: one app would animate from style to style.
        await tester.pumpWidget(const SizedBox());
        await pumpHome(tester, theme: appTheme(colour, Brightness.light));

        expect(find.byType(ScheduleList), findsOneWidget, reason: '$colour');
        expect(
          find.ancestor(
            of: find.byType(ScheduleList),
            matching: find.byType(Card),
          ),
          findsNothing,
          reason: '$colour',
        );
      }
    });

    testWidgets('marks the prayers that have passed today', (tester) async {
      await pumpHome(tester); // 12:09: Fajr and sunrise have passed

      expect(tester.widget<ScheduleList>(find.byType(ScheduleList)).passed, {
        Prayer.fajr,
        Prayer.sunrise,
      });
    });
  });

  group('the Qibla tab', () {
    /// Where the painting is after pressing the [tab], [wait] later.
    Future<Rect> paintingAfter(
      WidgetTester tester,
      String tab, {
      Duration wait = const Duration(seconds: 1),
    }) async {
      await tester.tap(find.byTooltip(tab));
      await tester.pump(); // starts to move
      await tester.pump(wait);
      return tester.getRect(find.byKey(paintingKey));
    }

    Future<void> pumpRoad(WidgetTester tester) => pumpHome(
      tester,
      theme: appTheme(AppColour.alGhatRoad, Brightness.light),
      screen: const Size(411, 960),
      statusBar: 39,
    );

    testWidgets('pressing it glides the painting up to the sky, and Times '
        'brings it back', (tester) async {
      await pumpRoad(tester);
      await tester.pump(); // measured and drawn in its place
      final before = tester.getRect(find.byKey(paintingKey));

      final halfway = await paintingAfter(
        tester,
        'Qibla',
        wait: const Duration(milliseconds: 450),
      );
      await tester.pump(const Duration(seconds: 1));
      final after = tester.getRect(find.byKey(paintingKey));
      final back = await paintingAfter(tester, 'Times');

      expect(after.width, closeTo(before.width, 0.001));
      expect(after.height, closeTo(before.height, 0.001));
      expect(after.top, greaterThan(before.top + 200));
      expect(halfway.top, inExclusiveRange(before.top + 20, after.top - 20));
      expect(back, before);
    });

    testWidgets('its ring stays clear of the ridge, and its words on the '
        'screen', (tester) async {
      await pumpRoad(tester);
      final picture = await paintingAfter(tester, 'Qibla');
      final ridge =
          picture.top + alGhatRoadPainting.subjectTop * picture.height;

      expect(tester.getRect(find.byType(QiblaRing)).bottom, lessThan(ridge));
      expect(tester.getRect(find.text('London')).top, greaterThan(ridge));
      expect(
        tester.getRect(find.textContaining('km to Makkah')).bottom,
        lessThan(960),
      );
    });

    testWidgets('with animations off, the painting is simply there', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpRoad(tester);
      await tester.tap(find.byTooltip('Qibla'));
      await tester.pump();
      await tester.pump();
      final start = tester.getRect(find.byKey(paintingKey));
      await tester.pump(const Duration(seconds: 1));

      expect(tester.getRect(find.byKey(paintingKey)), start);
    });

    testWidgets('reads the compass at the chosen place, only while open', (
      tester,
    ) async {
      final asked = <GeoPoint>[];
      final compass = StreamController<CompassReading>.broadcast();
      addTearDown(compass.close);
      await pumpHome(
        tester,
        place: ValueNotifier(eastLondonMosque),
        loadTimes: (chosen, _) async =>
            (timetable: sampleTimetable(), place: chosen, at: chosen!.point),
        compass: (at) {
          asked.add(at);
          return compass.stream;
        },
      );
      expect(compass.hasListener, isFalse);

      await tester.tap(find.byTooltip('Qibla'));
      await tester.pump();
      expect(compass.hasListener, isTrue);
      expect(asked, [eastLondonMosque.point]);

      await tester.tap(find.byTooltip('Alerts'));
      await tester.pump();
      expect(compass.hasListener, isFalse);
    });

    testWidgets('without a location, asks for a place', (tester) async {
      await pumpHome(
        tester,
        loadTimes: (_, _) async => throw const LocationUnavailable(),
      );
      await tester.tap(find.byTooltip('Qibla'));
      await tester.pump();

      expect(find.byType(QiblaTab), findsNothing);
      expect(find.text('Choose a place'), findsOneWidget);
    });
  });

  group('the prayer screen', () {
    Finder inCard(String text) => find.descendant(
      of: find.byType(NextPrayerCard),
      matching: find.text(text),
    );

    testWidgets('the top card shows only the next prayer and the time left', (
      tester,
    ) async {
      await pumpHome(tester); // 12:09: Asr starts at 14:17

      expect(inCard('Asr in'), findsOneWidget);
      expect(inCard('2:08:00'), findsOneWidget);
      expect(find.textContaining('until'), findsNothing);
    });

    testWidgets('reads each row out as one', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpHome(tester);

      expect(
        find.bySemanticsLabel(RegExp(r"^Fajr\s+05:04\s+Jama'ah 05:24$")),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('after midnight, counts down to Fajr, with no note about '
        'Isha', (tester) async {
      await pumpHome(tester, now: DateTime.utc(2026, 10, 25, 23, 30));

      expect(inCard('Fajr in'), findsOneWidget);
      expect(find.textContaining('Many scholars'), findsNothing);
    });

    testWidgets('shows when each prayer starts, without its end', (
      tester,
    ) async {
      await pumpHome(tester);

      expect(inTable('05:04'), findsOneWidget); // Fajr
      expect(inTable('11:50'), findsOneWidget); // Dhuhr
      expect(inTable('14:17'), findsOneWidget); // Asr
      expect(inTable('16:50'), findsOneWidget); // Maghrib
      expect(inTable('18:17'), findsOneWidget); // Isha
      expect(find.textContaining('05:04–'), findsNothing); // no end time
      expect(find.textContaining('18:17–'), findsNothing);
      expect(find.textContaining('Many scholars'), findsNothing);
      expect(find.byIcon(Icons.info_outline), findsNothing); // no info button
    });

    testWidgets('shows midnight in the list, and the other worked-out times '
        'only once ticked', (tester) async {
      await pumpHome(tester);

      expect(inTable('Midnight'), findsOneWidget);
      expect(inTable('22:57'), findsWidgets);
      expect(find.text('Imsak (precaution)'), findsNothing);
      expect(find.text('Worked out from these times'), findsNothing);
    });

    testWidgets('shows the ticked worked-out times, and says they are worked '
        'out', (tester) async {
      await pumpHome(
        tester,
        display: DisplaySettings()..hiddenExtras.value = {},
      );

      expect(find.text('Worked out from these times'), findsOneWidget);
      expect(find.text('Imsak (precaution)'), findsOneWidget);
      expect(find.text('04:54'), findsOneWidget);
      expect(find.text('Suhoor ends'), findsOneWidget);
      expect(find.text('06:39–06:54'), findsOneWidget); // after sunrise
      expect(find.text('11:45–11:50'), findsOneWidget); // before Dhuhr
      expect(find.text('16:30–16:50'), findsOneWidget); // before Maghrib
      expect(find.text('Midnight'), findsOneWidget);
      expect(find.text('Last third of the night'), findsOneWidget);
      expect(find.text('01:00'), findsOneWidget);
    });

    testWidgets('shows the worked-out times in 12-hour format when chosen', (
      tester,
    ) async {
      await pumpHome(
        tester,
        phoneIs24Hour: false,
        display: DisplaySettings()..hiddenExtras.value = {},
      );

      expect(find.text('4:54 AM'), findsOneWidget); // Imsak
      expect(find.text('6:39 AM–6:54 AM'), findsOneWidget);
    });

    testWidgets('leaves out the worked-out times that are not ticked', (
      tester,
    ) async {
      final display = DisplaySettings()..hiddenExtras.value = {};
      await pumpHome(tester, display: display);

      display.hiddenExtras.value = {ExtraTime.imsak, ExtraTime.forbidden};
      await tester.pump();

      expect(find.text('Imsak (precaution)'), findsNothing);
      expect(find.text('06:39–06:54'), findsNothing);
      expect(find.text('Midnight'), findsOneWidget);
    });

    testWidgets('the sliders button chooses which times show', (tester) async {
      final display = DisplaySettings();
      await pumpHome(tester, display: display);

      await tester.tap(find.byTooltip('Times shown'));
      await finishTransition(tester);
      await tester.tap(find.text('Imsak (precaution)'));
      await tester.pump();

      expect(display.hiddenExtras.value, isNot(contains(ExtraTime.imsak)));
    });

    testWidgets('speaks Arabic', (tester) async {
      await pumpHome(tester, locale: const Locale('ar'));

      expect(inCard('العصر بعد'), findsOneWidget); // next: Asr
      expect(find.text('منتصف الليل'), findsOneWidget);
      // The two dates joined by an Arabic comma: a dot beside Arabic
      // numerals reads as a zero (٠).
      expect(find.textContaining('أكتوبر، ١٤ جمادى الأولى'), findsOneWidget);
      expect(find.textContaining('·'), findsNothing);
    });
  });

  for (final style in AppColour.values) {
    testWidgets('every tab fits a narrow phone, in Arabic with 12-hour '
        'times (${style.name})', (tester) async {
      await pumpHome(
        tester,
        locale: const Locale('ar'),
        phoneIs24Hour: false,
        display: DisplaySettings()..hiddenExtras.value = {},
        theme: appTheme(style, Brightness.dark),
      );
      tester.view.physicalSize = const Size(320, 1600); // a small phone
      await tester.pump();

      for (final tab in ['التنبيهات', 'الإعدادات', 'الأوقات']) {
        await tester.tap(find.byTooltip(tab));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  }

  group('display settings', () {
    testWidgets('shows 12-hour times when chosen, for screen readers too', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final display = DisplaySettings()..clock.value = ClockFormat.twelveHour;
      await pumpHome(tester, display: display);

      expect(inTable('2:17 PM'), findsOneWidget); // Asr
      expect(inTable('3:15 PM'), findsOneWidget); // Asr jama'ah
      expect(find.textContaining('14:17'), findsNothing);
      expect(find.bySemanticsLabel(RegExp(r'^Asr\s+2:17 PM')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets("follows the phone's 12-hour setting until one is chosen", (
      tester,
    ) async {
      await pumpHome(tester, phoneIs24Hour: false);

      expect(inTable('2:17 PM'), findsOneWidget);
    });

    testWidgets('writes the alerts in 12-hour time on a 12-hour phone', (
      tester,
    ) async {
      final phone = FakeNotifications();

      await pumpHome(tester, notifications: phone, phoneIs24Hour: false);

      expect(phone.replaced.last.first.body, '2:17 PM · London');
    });

    testWidgets('hands the widgets each display choice as it changes', (
      tester,
    ) async {
      final published = <Map<String, dynamic>>[];
      final display = DisplaySettings();
      await pumpHome(
        tester,
        display: display,
        publishWidgets: (json) async =>
            published.add(jsonDecode(json) as Map<String, dynamic>),
      );

      display.clock.value = ClockFormat.twelveHour;
      display.hiddenTimes.value = {Prayer.sunrise};
      await tester.pump();

      final sunrise = (published.last['days'] as List).first['rows'][1] as Map;
      expect(published.last['is24Hour'], isFalse);
      expect(sunrise['hidden'], isTrue);
    });

    testWidgets('hides the chosen times, but still counts down to them', (
      tester,
    ) async {
      final display = DisplaySettings()
        ..hiddenTimes.value = {Prayer.sunrise, Prayer.asr};
      await pumpHome(tester, display: display);

      expect(find.text('Sunrise'), findsNothing);
      expect(inTable('14:17'), findsNothing);
      expect(find.text('2:08:00'), findsOneWidget); // to Asr
      expect(inTable('05:04'), findsOneWidget); // Fajr still shown
    });
  });

  testWidgets('names the source of the times under the place', (tester) async {
    await pumpHome(tester);
    expect(
      find.textContaining(
        'Source: ${String.fromCharCode(0x2068)}London Unified Prayer '
        'Timetable (East London Mosque)',
      ),
      findsOneWidget,
    );
  });

  for (final (locale, credit) in [
    (const Locale('en'), 'Source: Umm al-Qura Calendar'),
    (const Locale('ar'), 'المصدر: تقويم أم القرى'),
  ]) {
    testWidgets('credits the Umm al-Qura Calendar under the place '
        '(${locale.languageCode})', (tester) async {
      await pumpHome(
        tester,
        place: ValueNotifier(riyadh),
        loadTimes: showing(sampleSaudiTimetable(), place: riyadh),
        locale: locale,
      );

      expect(find.text(credit), findsOneWidget);
    });
  }

  testWidgets('shows the Hanafi Asr time when chosen', (tester) async {
    await pumpHome(tester, asr: AsrMethod.hanafi);

    expect(inTable('14:57'), findsOneWidget);
    expect(find.textContaining('14:17'), findsNothing);
    expect(find.text('2:48:00'), findsOneWidget); // to the Hanafi Asr
    expect(find.textContaining('only publishes the standard'), findsNothing);
  });

  testWidgets('switches to Hanafi from the Prayer calculation page', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Settings'));
    await finishTransition(tester);
    await tester.tap(find.text('Prayer calculation'));
    await finishTransition(tester);
    await tester.tap(find.text('Asr time'));
    await finishTransition(tester);
    await tester.tap(find.text('Hanafi'));
    await tester.tap(find.text('OK'));
    await finishTransition(tester);
    await tester.pageBack();
    await finishTransition(tester);
    await tester.tap(find.byTooltip('Times'));
    await tester.pump();

    expect(inTable('14:57'), findsOneWidget);
  });

  testWidgets('shows the place, and reloads after choosing another', (
    tester,
  ) async {
    final asked = <Place?>[];
    await pumpHome(
      tester,
      loadTimes: (chosen, now) {
        asked.add(chosen);
        return showing(sampleTimetable())(chosen, now);
      },
    );

    await tester.tap(find.text('London'));
    await finishTransition(tester);
    await tester.tap(find.text('Riyadh'));
    await finishTransition(tester);

    expect(asked, [london, riyadh]);
    expect(find.text('Riyadh'), findsOneWidget);
  });

  group('prayer alerts', () {
    testWidgets('asks permission once the first times load, then hands the '
        'phone alerts for them', (tester) async {
      final phone = FakeNotifications();

      await pumpHome(
        tester,
        alerts: PrayerAlerts.askFirst,
        notifications: phone,
      );

      expect(phone.asked, ['notify']);
      expect(phone.replaced.single.first.title, 'Asr');
      expect(phone.replaced.single.first.body, '14:17 · London');
    });

    testWidgets('follow a newly chosen place', (tester) async {
      final phone = FakeNotifications();
      await pumpHome(tester, notifications: phone);

      await tester.tap(find.text('London'));
      await finishTransition(tester);
      await tester.tap(find.text('Riyadh'));
      await finishTransition(tester);

      expect(phone.replaced.last.first.body, endsWith(' · Riyadh'));
      // Already answered (alerts on), so never asked again.
      expect(phone.asked, isEmpty);
    });

    testWidgets('are planned again when the app comes back to the front', (
      tester,
    ) async {
      final phone = FakeNotifications();
      await pumpHome(tester, notifications: phone);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(phone.replaced, hasLength(2));
    });
  });

  testWidgets('hands the home-screen widgets the times on screen, and again '
      'when the app comes back to the front', (tester) async {
    final published = <Map<String, dynamic>>[];
    await pumpHome(
      tester,
      publishWidgets: (json) async =>
          published.add(jsonDecode(json) as Map<String, dynamic>),
    );

    expect(published.single['place'], 'London');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(published, hasLength(2));
  });

  testWidgets('loads the times again when it comes back in a new month: '
      'December brings the next year too', (tester) async {
    var now = DateTime.utc(2026, 11, 30, 12);
    final loadedAt = <DateTime>[];
    await pumpHome(
      tester,
      clock: () => now,
      loadTimes: (chosen, at) {
        loadedAt.add(at);
        return showing(sampleTimetable())(chosen, at);
      },
    );
    Future<void> comeBack() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
    }

    await comeBack();
    expect(loadedAt, hasLength(1)); // the same month: nothing new

    now = DateTime.utc(2026, 12, 1, 12);
    await comeBack();
    await comeBack();
    expect(loadedAt, hasLength(2)); // once for the new month
  });

  testWidgets('says "Your location" for times calculated for my spot', (
    tester,
  ) async {
    final calculated = calculateTimetable(
      latitude: 53.4808,
      longitude: -2.2426,
      timeZone: 'Europe/London',
      year: 2026,
      method: CalculatedMethod.muslimWorldLeague,
    );

    await pumpHome(
      tester,
      place: ValueNotifier(null),
      loadTimes: showing(calculated, place: null),
    );

    expect(find.text('Your location'), findsOneWidget);
  });

  group('an official Saudi timetable', () {
    final saudi = showing(sampleSaudiTimetable(), place: riyadh);

    testWidgets('hides the Jama\'ah column, which it does not have', (
      tester,
    ) async {
      await pumpHome(tester, place: ValueNotifier(riyadh), loadTimes: saudi);

      expect(inTable('04:38'), findsOneWidget); // Fajr start
      expect(find.text("Jama'ah"), findsNothing);
    });

    testWidgets('notes it only publishes the standard Asr', (tester) async {
      await pumpHome(
        tester,
        place: ValueNotifier(riyadh),
        loadTimes: saudi,
        asr: AsrMethod.hanafi,
      );

      expect(inTable('14:53'), findsOneWidget); // the official Asr
      expect(
        find.text('This timetable only publishes the standard Asr time.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('names the method of calculated times, in both languages', (
    tester,
  ) async {
    final calculated = calculateTimetable(
      latitude: 51.5072,
      longitude: -0.1276,
      timeZone: 'Europe/London',
      year: 2026,
      method: CalculatedMethod.muslimWorldLeague,
    );

    await pumpHome(tester, loadTimes: showing(calculated));
    expect(find.text('Method: Muslim World League'), findsOneWidget);
    expect(find.textContaining('Calculated (muslimWorldLeague)'), findsNothing);

    await pumpHome(
      tester,
      loadTimes: showing(calculated),
      locale: const Locale('ar'),
    );
    expect(find.text('الطريقة: رابطة العالم الإسلامي'), findsOneWidget);
  });

  group('prayer calculation', () {
    testWidgets('works the times out again when a choice changes', (
      tester,
    ) async {
      final calculation = CalculationSettings();
      var loads = 0;
      await pumpHome(
        tester,
        calculation: calculation,
        loadTimes: (chosen, now) {
          loads++;
          return showing(sampleTimetable())(chosen, now);
        },
      );
      expect(loads, 1);

      calculation.minutes.value = {Prayer.fajr: 2};
      await tester.pump();

      expect(loads, 2);
    });

    testWidgets('an older, slower load never replaces newer times', (
      tester,
    ) async {
      final calculation = CalculationSettings();
      final first = Completer<ResolvedTimes>();
      final second = Completer<ResolvedTimes>();
      final loads = [first, second];
      final published = <String>[];
      await pumpHome(
        tester,
        calculation: calculation,
        loadTimes: (_, _) => loads.removeAt(0).future,
        publishWidgets: (json) async => published.add(json),
      );

      calculation.minutes.value = {Prayer.fajr: 2};
      await tester.pump();
      second.complete((
        timetable: adjustTimetable(sampleTimetable(), const {Prayer.fajr: 2}),
        place: london,
        at: london.point,
      ));
      await tester.pump();
      first.complete((
        timetable: sampleTimetable(),
        place: london,
        at: london.point,
      ));
      await tester.pump();

      expect(inTable('05:06'), findsOneWidget);
      expect(published, hasLength(1));
      expect(published.single, contains('"05:06"'));
    });

    testWidgets('labels adjusted times with what moved', (tester) async {
      final adjusted = adjustTimetable(sampleTimetable(), const {
        Prayer.fajr: 2,
      });

      await pumpHome(tester, loadTimes: showing(adjusted));

      expect(inTable('05:06'), findsOneWidget); // published as 05:04
      expect(find.textContaining('Adjusted: Fajr'), findsOneWidget);
      expect(
        find.textContaining('London Unified Prayer Timetable'),
        findsOneWidget,
      );
    });

    testWidgets('says when minute changes put the times out of order, with '
        'a way to fix them', (tester) async {
      await pumpHome(
        tester,
        loadTimes: (_, _) async => throw const TimesOutOfOrder('test'),
      );

      expect(
        find.text(
          'Your minute changes put the prayer times out of order. '
          'Please change them.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Prayer calculation'));
      await finishTransition(tester);

      expect(find.text('Minute changes'), findsOneWidget); // the page
    });
  });

  testWidgets('names even a method it does not know', (tester) async {
    final sample = sampleTimetable();
    final unknownMethod = Timetable(
      sourceId: 'calculated-someNewMethod',
      sourceName: 'Should not be shown as a source name',
      timeZone: sample.timeZone,
      days: sample.days,
    );

    await pumpHome(tester, loadTimes: showing(unknownMethod));

    expect(find.text('Method: someNewMethod'), findsOneWidget);
    expect(find.textContaining('Should not be shown'), findsNothing);
  });

  testWidgets('shows prayer names and labels in Arabic', (tester) async {
    await pumpHome(tester, locale: const Locale('ar'));

    expect(find.text('لندن'), findsOneWidget); // the place card
    expect(find.text('الفجر'), findsOneWidget);
    expect(find.text('٢:٠٨:٠٠'), findsOneWidget); // in Arabic numerals
    expect(find.textContaining('جمادى الأولى'), findsOneWidget);
    expect(find.textContaining('المصدر:'), findsOneWidget); // under the place
  });

  testWidgets('tells screen readers it is loading', (tester) async {
    final semantics = tester.ensureSemantics();
    final loading = Completer<ResolvedTimes>();

    await pumpHome(tester, loadTimes: (_, _) => loading.future);

    expect(find.bySemanticsLabel('Loading prayer times'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('tells screen readers when the place is automatic', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await pumpHome(
      tester,
      place: ValueNotifier(null),
      loadTimes: showing(sampleTimetable()),
    );
    expect(find.bySemanticsLabel(RegExp('Use my location')), findsOneWidget);
    semantics.dispose();
  });

  group('when there are no times', () {
    testWidgets('explains a missing location and offers the place list', (
      tester,
    ) async {
      await pumpHome(
        tester,
        place: ValueNotifier(null),
        loadTimes: (_, _) async => throw const LocationUnavailable(),
      );

      expect(find.textContaining("Couldn't find your location"), findsOne);
      await tester.tap(find.text('Choose a place'));
      await finishTransition(tester);
      expect(find.text('Use my location'), findsOneWidget);
    });

    testWidgets('explains when times cannot be calculated near the poles', (
      tester,
    ) async {
      await pumpHome(
        tester,
        place: ValueNotifier(null),
        loadTimes: (_, _) async =>
            throw const CalculationUnavailable('80° is inside a polar circle'),
      );

      expect(find.textContaining("can't be calculated"), findsOneWidget);
      expect(find.text('Choose a place'), findsOneWidget);
      // The user's own settings can cause it too.
      await tester.tap(find.text('Prayer calculation'));
      await finishTransition(tester);
      expect(find.text('Minute changes'), findsOneWidget); // the page
    });

    testWidgets('opens the place list by itself on a first launch', (
      tester,
    ) async {
      await pumpHome(
        tester,
        place: ValueNotifier(null),
        isFirstLaunch: true,
        loadTimes: (_, _) async => throw const LocationUnavailable(),
      );
      await finishTransition(tester);

      expect(find.text('Use my location'), findsOneWidget);
    });

    testWidgets('a first launch that works is remembered as automatic', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await SharedPreferences.getInstance();
      final saved = SavedPlace(storage, places: samplePlaces);

      await pumpHome(tester, place: saved, isFirstLaunch: saved.isFirstLaunch);

      // So the next launch is not a "first launch" again.
      expect(storage.getString('place'), 'automatic');
    });

    testWidgets('but not on later launches', (tester) async {
      await pumpHome(
        tester,
        place: ValueNotifier(null),
        loadTimes: (_, _) async => throw const LocationUnavailable(),
      );
      await finishTransition(tester);

      expect(find.text('Use my location'), findsNothing);
    });

    testWidgets('offers to try again when loading fails', (tester) async {
      var loads = 0;
      await pumpHome(
        tester,
        loadTimes: (_, _) async {
          loads++;
          throw const FileSystemException('Storage unavailable');
        },
      );

      expect(find.textContaining("Couldn't load prayer times"), findsOne);

      await tester.tap(find.text('Try again'));
      await tester.pump();

      expect(loads, 2);
    });

    testWidgets('offers to try again when today is not in the timetable', (
      tester,
    ) async {
      // The sample only has 25 and 26 October 2026.
      await pumpHome(tester, now: DateTime.utc(2027, 1, 1, 12));

      expect(find.text('Try again'), findsOneWidget);
    });
  });
}
