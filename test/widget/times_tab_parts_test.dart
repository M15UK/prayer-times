import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/clock_text.dart';
import 'package:prayer_times/screens/next_prayer_card.dart';
import 'package:prayer_times/screens/prayer_icons.dart';
import 'package:prayer_times/screens/schedule_list.dart';
import 'package:prayer_times/screens/top_tabs.dart';

import '../unit/data/sample_timetable.dart';

Future<void> pumpIn(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: ListView(children: [child])),
  ),
);

/// A time in the list (or a start and end), by what it reads out.
Finder range(String label) => find.byWidgetPredicate(
  (widget) => switch (widget) {
    TimeRange(label: final shown) ||
    AlignedTime(label: final shown) => shown == label,
    _ => false,
  },
);

void main() {
  setUpAll(tzdata.initializeTimeZones);

  group('the times list', () {
    final day = sampleTimetable().days['2026-10-25']!;
    const ends = {
      Prayer.fajr: '06:39',
      Prayer.dhuhr: '14:17',
      Prayer.asr: '16:50',
      Prayer.maghrib: '18:17',
      Prayer.isha: '23:01',
    };

    testWidgets('shows each prayer from start to end, sunrise and midnight '
        "as one time, and the jama'ah under it", (tester) async {
      await pumpIn(
        tester,
        ScheduleList(
          day: day,
          asr: AsrMethod.standard,
          ends: ends,
          highlight: Prayer.asr,
          is24Hour: true,
          midnight: '23:01',
        ),
      );

      expect(range('05:04–06:39'), findsOneWidget);
      expect(range('06:39'), findsOneWidget); // sunrise
      expect(range('18:17–23:01'), findsOneWidget); // Isha
      expect(find.text('Midnight'), findsOneWidget);
      expect(range('23:01'), findsOneWidget);
      // Jama'ah in its own faint column, headed once, and read out in full.
      expect(find.text("JAMA'AH"), findsOneWidget);
      expect(range('05:24'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r"^Fajr\s+05:04–06:39\s+Jama'ah 05:24$")),
        findsOneWidget,
      );
    });

    testWidgets('lines every time up on its colon, in both columns, in '
        'English and Arabic, whatever the widths of its digits', (
      tester,
    ) async {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ListView(
                children: [
                  ScheduleList(
                    day: day,
                    asr: AsrMethod.standard,
                    ends: const {},
                    highlight: Prayer.asr,
                    passed: const {Prayer.fajr},
                    is24Hour: false, // 5:04 and 11:01: different widths
                    midnight: '23:01',
                  ),
                ],
              ),
            ),
          ),
        );
        final colons = [
          for (final colon
              in find
                  .descendant(
                    of: find.byType(AlignedTime),
                    matching: find.text(':'),
                  )
                  .evaluate())
            tester.getCenter(find.byElementPredicate((e) => e == colon)).dx,
        ];
        // One place per column: the prayers' times, then the jama'ah.
        final places = <double>[];
        for (final x in colons) {
          if (!places.any((place) => (place - x).abs() < 0.5)) places.add(x);
        }

        expect(colons.length, greaterThanOrEqualTo(7), reason: '$locale');
        expect(places, hasLength(2), reason: '$locale: $colons');
      }
    });

    testWidgets("draws every time the same size and weight: the next "
        "prayer's, the passed ones and the jama'ah times alike", (
      tester,
    ) async {
      await pumpIn(
        tester,
        ScheduleList(
          day: day,
          asr: AsrMethod.standard,
          ends: const {},
          highlight: Prayer.asr,
          passed: const {Prayer.fajr},
          is24Hour: true,
        ),
      );
      final digits = [
        for (final text in tester.widgetList<Text>(
          find.descendant(
            of: find.byType(AlignedTime),
            matching: find.byType(Text),
          ),
        ))
          if (RegExp(r'\d').hasMatch(text.data ?? '')) text.style,
      ];

      expect(digits.length, greaterThanOrEqualTo(20)); // hours and minutes
      expect(digits.map((style) => style?.fontSize).toSet(), hasLength(1));
      expect(digits.map((style) => style?.fontWeight).toSet(), hasLength(1));
    });

    testWidgets('prints the prayers that have passed in a lighter ink', (
      tester,
    ) async {
      await pumpIn(
        tester,
        ScheduleList(
          day: day,
          asr: AsrMethod.standard,
          ends: ends,
          highlight: Prayer.asr,
          passed: const {Prayer.fajr, Prayer.sunrise},
          is24Hour: true,
        ),
      );
      final faint = Theme.of(tester.element(find.text('Fajr')))
          .colorScheme
          .onSurfaceVariant;

      expect(tester.widget<Text>(find.text('Fajr')).style?.color, faint);
      expect(tester.widget<Text>(find.text('Sunrise')).style?.color, faint);
      expect(
        tester.widget<Text>(find.text('Dhuhr')).style?.color,
        isNot(faint),
      );
    });

    testWidgets('leaves out hidden prayers and an unknown midnight', (
      tester,
    ) async {
      await pumpIn(
        tester,
        ScheduleList(
          day: day,
          asr: AsrMethod.standard,
          ends: ends,
          highlight: null,
          is24Hour: true,
          hidden: const {Prayer.sunrise},
        ),
      );

      expect(find.text('Sunrise'), findsNothing);
      expect(find.text('Midnight'), findsNothing);
      expect(find.text('Fajr'), findsOneWidget);
    });
  });

  group('the next prayer card', () {
    late tz.Location london;
    setUp(() => london = tz.getLocation('Europe/London'));
    tz.TZDateTime at(int hour, int minute) =>
        tz.TZDateTime(london, 2026, 10, 25, hour, minute);

    testWidgets('shows only the next prayer and the time left, read out as '
        'one sentence', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpIn(
        tester,
        NextPrayerCard(
          now: at(14, 30),
          next: (prayer: Prayer.maghrib, start: at(16, 50)),
        ),
      );

      expect(find.text('Maghrib in'), findsOneWidget); // reads as a countdown
      expect(find.text('2:20:00'), findsOneWidget);
      expect(find.textContaining('until'), findsNothing);
      expect(find.textContaining('–'), findsNothing); // no start–end range
      expect(find.bySemanticsLabel('Maghrib in 2:20:00'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('shows nothing when there is no next prayer', (tester) async {
      await pumpIn(tester, NextPrayerCard(now: at(23, 30), next: null));

      expect(find.byType(Card), findsNothing);
    });

    testWidgets('on Sky, sits edge to edge on the colour of the sky, in '
        'white', (tester) async {
      const field = Color(0xFF2F62A0);
      await pumpIn(
        tester,
        NextPrayerCard(
          now: at(14, 30),
          next: (prayer: Prayer.maghrib, start: at(16, 50)),
          field: field,
        ),
      );

      expect(find.byType(Card), findsNothing);
      // A real sky: the colour at the top, lighter towards the horizon.
      final sky = tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .map((box) => (box.decoration as BoxDecoration?)?.gradient)
          .whereType<LinearGradient>()
          .toList();
      expect(sky.first.colors.first, field);
      expect(
        sky.first.colors.last.computeLuminance(),
        greaterThan(field.computeLuminance()),
      );
      // Below the horizon, a glow fading into the page.
      expect(sky.last.colors.last.a, 0);
      expect(
        tester.widget<Text>(find.text('Maghrib in')).style?.color,
        Colors.white,
      );
    });

    testWidgets('on Sky\'s painting, draws nothing over it: no band, no '
        'line, no glow', (tester) async {
      await pumpIn(
        tester,
        NextPrayerCard(
          now: at(14, 30),
          next: (prayer: Prayer.maghrib, start: at(16, 50)),
          field: const Color(0xFF2F62A0),
          onPicture: true,
        ),
      );
      final colours = [
        for (final box in tester.widgetList<Container>(find.byType(Container)))
          if (box.decoration case BoxDecoration(:final gradient?))
            ...gradient.colors
          else
            ?box.color,
      ];

      expect(colours.map((colour) => colour.a), everyElement(0));
    });

    testWidgets('without Sky, the same band in the style\'s quiet card '
        'colour, with dark words', (tester) async {
      await pumpIn(
        tester,
        NextPrayerCard(
          now: at(14, 30),
          next: (prayer: Prayer.maghrib, start: at(16, 50)),
        ),
      );
      final colours = Theme.of(tester.element(find.text('Maghrib in')))
          .colorScheme;
      final band = tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .map((box) => (box.decoration as BoxDecoration?)?.gradient)
          .whereType<LinearGradient>()
          .first;

      expect(find.byType(Card), findsNothing);
      expect(band.colors, everyElement(colours.surfaceContainerLow));
      expect(
        tester.widget<Text>(find.text('Maghrib in')).style?.color,
        colours.onSurfaceVariant,
      );
    });

    testWidgets('keeps the countdown on one line at the largest text size, '
        'on a narrow phone', (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final field in [null, const Color(0xFF2F62A0)]) {
        await pumpIn(
          tester,
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: NextPrayerCard(
              now: at(4, 30),
              next: (prayer: Prayer.isha, start: at(18, 17)),
              field: field,
            ),
          ),
        );

        expect(
          find.ancestor(
            of: find.text('13:47:00'),
            matching: find.byType(FittedBox),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('the countdown is well above the largest text size, and a '
        'little thick, to read at a glance', (tester) async {
      await pumpIn(
        tester,
        NextPrayerCard(
          now: at(14, 30),
          next: (prayer: Prayer.maghrib, start: at(16, 50)),
        ),
      );
      final countdown = find.byType(ClockText);
      final largest = Theme.of(tester.element(countdown))
          .textTheme
          .displayLarge
          ?.fontSize;

      final style = tester.widget<ClockText>(countdown).style;
      expect(style?.fontSize, greaterThanOrEqualTo((largest ?? 57) * 1.25));
      expect(style?.fontWeight, FontWeight.w500);
    });
  });

  testWidgets('on Sky, the open tab is a white circle and the others are '
      'white rings', (tester) async {
    const field = Color(0xFF2F62A0);
    await pumpIn(
      tester,
      TopTabs(
        tabs: const [
          (icon: Icons.schedule, name: 'Times'),
          (icon: Icons.notifications_none, name: 'Alerts'),
        ],
        selected: 0,
        onSelected: (_) {},
        field: field,
      ),
    );
    final [open, other] = tester
        .widgetList<IconButton>(find.byType(IconButton))
        .toList();

    expect(open.style?.backgroundColor?.resolve({}), Colors.white);
    expect(other.style?.side?.resolve({})?.color.a, greaterThan(0));
  });

  testWidgets('without Sky, the closed tabs are rings too, in the style\'s '
      'own ink', (tester) async {
    await pumpIn(
      tester,
      TopTabs(
        tabs: const [
          (icon: Icons.schedule, name: 'Times'),
          (icon: Icons.notifications_none, name: 'Alerts'),
        ],
        selected: 0,
        onSelected: (_) {},
      ),
    );
    final other = tester.widgetList<IconButton>(find.byType(IconButton)).last;

    expect(other.style?.side?.resolve({})?.color.a, greaterThan(0));
  });

  testWidgets('shows AM and PM smaller and fainter than the digits', (
    tester,
  ) async {
    await pumpIn(tester, const ClockText('6:00 AM–7:42 AM'));

    final text = tester.widget<Text>(find.text('6:00 AM–7:42 AM'));
    final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
    final digits = spans.firstWhere((span) => span.text == '6:00');
    final marker = spans.firstWhere((span) => span.text == ' AM');
    expect(marker.style?.fontSize, isNotNull);
    expect(digits.style, isNull); // the base style, full size
  });

  testWidgets('spaces the small capitals in English but never in Arabic, '
      'where spacing breaks the joined letters', (tester) async {
    final day = sampleTimetable().days['2026-10-25']!;
    for (final (locale, heading, spacing) in [
      (const Locale('en'), "JAMA'AH", 1.3),
      (const Locale('ar'), 'الإقامة', 0.0),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ScheduleList(
              day: day,
              asr: AsrMethod.standard,
              ends: const {},
              highlight: null,
              is24Hour: true,
            ),
          ),
        ),
      );

      final style = tester.widget<Text>(find.text(heading)).style;
      expect(style?.letterSpacing, spacing, reason: '$locale');
    }
  });

  testWidgets('marks each time with its own icon, with no lines between '
      'them', (tester) async {
    await pumpIn(
      tester,
      ScheduleList(
        day: sampleTimetable().days['2026-10-25']!,
        asr: AsrMethod.standard,
        ends: const {},
        highlight: null,
        is24Hour: true,
        midnight: '22:57',
      ),
    );

    // One icon per row, the same shapes as the home-screen widgets.
    expect(find.byType(PrayerIcon), findsNWidgets(7));
    expect(find.byType(Divider), findsNothing);
  });

  testWidgets("at large text sizes the rows stack, and jama'ah keeps its "
      'label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: ListView(
              children: [
                ScheduleList(
                  day: sampleTimetable().days['2026-10-25']!,
                  asr: AsrMethod.standard,
                  ends: const {Prayer.fajr: '06:39'},
                  highlight: null,
                  is24Hour: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text("Jama'ah 05:24"), findsOneWidget);
    expect(find.text("JAMA'AH"), findsNothing); // no column heading
    expect(tester.takeException(), isNull);
  });

  test('reads the icon paths, and refuses commands it does not know', () {
    expect(
      symbolPath('M0,0L960,0L960,960Q480,480 0,960Z').getBounds().width,
      960,
    );
    expect(() => symbolPath('M0,0C1,1 2,2 3,3'), throwsFormatException);
  });
}
