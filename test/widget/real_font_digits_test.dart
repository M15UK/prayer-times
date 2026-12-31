import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/hijri_month.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/clock_text.dart';
import 'package:prayer_times/screens/month_timetable.dart';
import 'package:prayer_times/screens/next_prayer_card.dart';
import 'package:prayer_times/screens/schedule_list.dart';

// The other tests draw in Flutter's stand-in font, where every digit is as
// wide as the next, so they can't see uneven digits. These use the
// app's own font, as the phone does.

const _digits = {'ar': '٠١٢٣٤٥٦٧٨٩', 'en': '0123456789'};

final _digit = RegExp('[0-9٠-٩]');

/// The London times of 31 December 2026, the day the user saw them uneven:
/// narrow digits (٠, ١) beside wide ones (٣, ٥) in the same column.
const _day = DayTimes(
  start: {
    Prayer.fajr: '06:26',
    Prayer.sunrise: '08:03',
    Prayer.dhuhr: '12:09',
    Prayer.asr: '13:45',
    Prayer.maghrib: '16:04',
    Prayer.isha: '17:41',
  },
  jamaah: {
    Prayer.fajr: '06:46',
    Prayer.dhuhr: '12:45',
    Prayer.asr: '14:30',
    Prayer.maghrib: '16:11',
    Prayer.isha: '19:30',
  },
);

Widget _app(String language, Widget child) => MaterialApp(
  locale: Locale(language),
  theme: _inAppFont(appTheme(AppColour.valley, Brightness.light)),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: ListView(children: [child])),
);

/// [theme] with the app's font first, so English is drawn in it too (a
/// phone's own font isn't there in a test).
ThemeData _inAppFont(ThemeData theme) =>
    theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: appFont));

/// The box each character of [paragraph] that [wanted] matches fills on
/// screen.
Iterable<Rect> _boxes(RenderParagraph paragraph, RegExp wanted) sync* {
  final text = paragraph.text.toPlainText();
  for (final match in wanted.allMatches(text)) {
    final box = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: match.start, extentOffset: match.end),
        )
        .single
        .toRect();
    yield box.shift(paragraph.localToGlobal(Offset.zero));
  }
}

/// Where the middle of each digit in [paragraph] is on screen.
Iterable<double> _digitCentres(RenderParagraph paragraph) =>
    _boxes(paragraph, _digit).map((box) => box.center.dx);

void main() {
  setUpAll(() async {
    final font = File('assets/fonts/readex_pro/ReadexPro-Variable.ttf')
        .readAsBytesSync();
    await (FontLoader(
      appFont,
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
  });

  for (final (language, is24Hour) in [
    ('ar', false),
    ('ar', true),
    ('en', false),
    ('en', true),
  ]) {
    testWidgets('in the real font, every digit in the list sits exactly under '
        'the one above it ($language, ${is24Hour ? 24 : 12}-hour)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          language,
          ScheduleList(
            day: _day,
            asr: AsrMethod.standard,
            ends: const {},
            highlight: Prayer.isha,
            passed: const {Prayer.fajr, Prayer.sunrise},
            is24Hour: is24Hour,
          ),
        ),
      );
      final centres = [
        for (final piece
            in find
                .descendant(
                  of: find.byType(AlignedTime),
                  matching: find.byType(RichText),
                )
                .evaluate())
          ..._digitCentres(piece.renderObject! as RenderParagraph),
      ];
      final places = <double>[];
      for (final x in centres) {
        if (!places.any((place) => (place - x).abs() < 0.5)) places.add(x);
      }

      expect(centres.length, greaterThanOrEqualTo(33));
      // Two columns of times, each two hour digits and two minute digits.
      expect(places, hasLength(8), reason: '$places');
    });
  }

  for (final (language, is24Hour, places) in [
    // Three digits in a column, or four where an hour has two.
    ('ar', false, 3 + 3 + 4 + 3 + 3 + 4),
    ('en', false, 3 + 3 + 4 + 3 + 3 + 4),
    ('ar', true, 6 * 4),
    ('en', true, 6 * 4),
  ]) {
    testWidgets('in the real font, the monthly timetable lines up on its '
        'colons, from 12:09 to 1:00 too ($language, ${is24Hour ? 24 : 12} '
        'hour)', (tester) async {
      tester.view.physicalSize = const Size(411, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const month = HijriMonth(1448, 7);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MonthTimetable(
            bar: const SizedBox.shrink(),
            month: month,
            today: month.date(3), // its digits are heavier
            timesOn: (date) => date.day.isEven
                ? _day
                : const DayTimes(
                    start: {
                      Prayer.fajr: '03:10',
                      Prayer.sunrise: '05:31',
                      Prayer.dhuhr: '13:00',
                      Prayer.asr: '17:05',
                      Prayer.maghrib: '21:59',
                      Prayer.isha: '23:11',
                    },
                  ),
            isLoading: (_) => false,
            asr: AsrMethod.standard,
            is24Hour: is24Hour,
          ),
        ),
      );
      final centres = [
        for (final piece in find.byType(RichText).evaluate())
          if (piece.renderObject case final RenderParagraph paragraph
              when paragraph.text.toPlainText().contains(':'))
            ..._digitCentres(paragraph),
      ];
      final distinct = <double>[];
      for (final x in centres) {
        if (!distinct.any((place) => (place - x).abs() < 0.5)) distinct.add(x);
      }

      // Eight days or more on screen, today's among them.
      expect(centres.length, greaterThanOrEqualTo(8 * 6 * 3));
      expect(distinct, hasLength(places), reason: '$distinct');
    });
  }

  for (final language in _digits.keys) {
    testWidgets('in the real font, AM and PM stand close to their time, '
        'however many digits its hour has ($language)', (tester) async {
      await tester.pumpWidget(
        _app(
          language,
          const ScheduleList(
            day: _day,
            asr: AsrMethod.standard,
            ends: {},
            highlight: null,
            is24Hour: false,
          ),
        ),
      );
      final times = find.byType(AlignedTime);
      expect(times, findsNWidgets(11));

      for (var i = 0; i < 11; i++) {
        final pieces = [
          for (final piece
              in find
                  .descendant(of: times.at(i), matching: find.byType(RichText))
                  .evaluate())
            piece.renderObject! as RenderParagraph,
        ];
        Rect together(RegExp wanted) =>
            [for (final piece in pieces) ..._boxes(piece, wanted)]
                .reduce((a, b) => a.expandToInclude(b));
        final digits = together(_digit);
        final marker = together(RegExp('AM|PM|ص|م'));
        final gap = language == 'ar'
            ? digits.left - marker.right
            : marker.left - digits.right;

        expect(
          gap,
          inInclusiveRange(2, 6),
          reason: tester.widget<AlignedTime>(times.at(i)).label,
        );
      }
    });
  }

  for (final MapEntry(key: language, value: digits) in _digits.entries) {
    for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w700]) {
      testWidgets('in the real font, a clock keeps its width whatever its '
          'digits ($language, ${weight.value})', (tester) async {
        final widths = <double>{};
        for (final digit in digits.split('')) {
          await tester.pumpWidget(
            _app(
              language,
              Center(
                child: ClockText(
                  '$digit:$digit$digit:$digit$digit',
                  style: withWeight(
                    const TextStyle(fontFamily: appFont, fontSize: 72),
                    weight,
                  ),
                ),
              ),
            ),
          );
          widths.add(tester.getSize(find.byType(ClockText)).width);
        }

        expect(widths, hasLength(1), reason: '$widths');
      });
    }
  }

  testWidgets('the big countdown keeps its digits close, as the font spaces '
      'them', (tester) async {
    await tester.pumpWidget(
      _app(
        'ar',
        NextPrayerCard(
          next: (
            prayer: Prayer.isha,
            start: tz.TZDateTime.utc(2026, 12, 31, 17, 41),
          ),
          now: DateTime.utc(2026, 12, 31, 16, 30),
        ),
      ),
    );
    final countdown = tester.widget<ClockText>(find.byType(ClockText));

    expect(countdown.style?.fontFeatures, naturalDigits);
  });
}
