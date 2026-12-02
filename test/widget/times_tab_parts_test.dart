import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/clock_text.dart';
import 'package:prayer_times/screens/now_next_card.dart';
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

      expect(find.text('05:04–06:39'), findsOneWidget);
      expect(find.text('06:39'), findsOneWidget); // sunrise
      expect(find.text('18:17–23:01'), findsOneWidget); // Isha
      // The one end the source doesn't publish says it is worked out.
      expect(find.text('Islamic midnight (worked out)'), findsOneWidget);
      expect(find.text('23:01'), findsOneWidget);
      // Jama'ah in its own faint column, headed once, and read out in full.
      expect(find.text("JAMA'AH"), findsOneWidget);
      expect(find.text('05:24'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r"^Fajr\s+05:04–06:39\s+Jama'ah 05:24$")),
        findsOneWidget,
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
      expect(find.textContaining('Islamic midnight'), findsNothing);
      expect(find.text('Fajr'), findsOneWidget);
    });
  });

  group('the now and next card', () {
    late tz.Location london;
    setUp(() => london = tz.getLocation('Europe/London'));
    tz.TZDateTime at(int hour, int minute) =>
        tz.TZDateTime(london, 2026, 10, 25, hour, minute);

    testWidgets('shows the prayer now with its end, and the next prayer '
        'with a countdown and its start and end', (tester) async {
      await pumpIn(
        tester,
        NowNextCard(
          now: at(14, 30),
          latest: (prayer: Prayer.asr, end: at(16, 50)),
          running: true,
          next: (prayer: Prayer.maghrib, start: at(16, 50), end: at(18, 17)),
          is24Hour: true,
        ),
      );

      expect(find.text('NOW'), findsOneWidget);
      expect(find.text('Asr'), findsOneWidget);
      expect(find.text('until 16:50'), findsOneWidget);
      expect(find.text('NEXT PRAYER'), findsOneWidget);
      expect(find.text('Maghrib'), findsOneWidget);
      expect(find.text('2:20:00'), findsOneWidget);
      expect(find.text('16:50–18:17'), findsOneWidget);
    });

    testWidgets('shows the prayer that ended last when none is running', (
      tester,
    ) async {
      await pumpIn(
        tester,
        NowNextCard(
          now: at(23, 30),
          latest: (prayer: Prayer.isha, end: at(23, 1)),
          running: false,
          next: null,
          is24Hour: false,
        ),
      );

      expect(find.text('ENDED'), findsOneWidget);
      expect(find.text('Isha'), findsOneWidget);
      // Isha's end is worked out, so it says what it is.
      expect(find.text('11:01 PM (Islamic midnight)'), findsOneWidget);
      expect(find.text('NEXT PRAYER'), findsNothing);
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
    for (final (locale, label, spacing) in [
      (const Locale('en'), 'NEXT PRAYER', 1.3),
      (const Locale('ar'), 'الصلاة القادمة', 0.0),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: NowNextCard(
              now: DateTime.utc(2026, 10, 25, 12),
              latest: null,
              running: false,
              next: (
                prayer: Prayer.asr,
                start: tz.TZDateTime.utc(2026, 10, 25, 14, 17),
                end: null,
              ),
              is24Hour: true,
            ),
          ),
        ),
      );

      expect(
        tester.widget<Text>(find.text(label)).style?.letterSpacing,
        spacing,
      );
    }
  });
}
