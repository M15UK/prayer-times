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

import '../unit/data/sample_timetable.dart';

Future<void> pumpIn(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: ListView(children: [child])),
  ),
);

/// The start and end (or single time) of a row, by what it reads out.
Finder range(String label) => find.byWidgetPredicate(
  (widget) => widget is TimeRange && widget.label == label,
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
      expect(find.text('05:24'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r"^Fajr\s+05:04–06:39\s+Jama'ah 05:24$")),
        findsOneWidget,
      );
    });

    testWidgets('writes each row\'s times as one piece, every row ending at '
        'the same edge, single times too', (tester) async {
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
      Finder drawn(String label) =>
          find.descendant(of: range(label), matching: find.byType(RichText));

      expect(drawn('05:04–06:39'), findsOneWidget);
      final edge = tester.getRect(drawn('05:04–06:39')).right;
      expect(tester.getRect(drawn('06:39')).right, edge); // sunrise
      expect(tester.getRect(drawn('23:01')).right, edge); // midnight
      expect(tester.getRect(drawn('18:17–23:01')).right, edge); // Isha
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
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is AnimatedContainer &&
              widget.decoration == const BoxDecoration(color: field),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.text('Maghrib in')).style?.color,
        Colors.white,
      );
    });

    testWidgets('without Sky, is a plain card', (tester) async {
      await pumpIn(
        tester,
        NextPrayerCard(
          now: at(14, 30),
          next: (prayer: Prayer.maghrib, start: at(16, 50)),
        ),
      );

      expect(find.byType(Card), findsOneWidget);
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
