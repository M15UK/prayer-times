import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/calendar_tab.dart';
import 'package:prayer_times/screens/sky_painting.dart';

import 'home_screen_test.dart' show pumpHome;

/// 31 December 2026, 20:00 in London: 22 Rajab 1448.
final _newYearsEve = DateTime.utc(2026, 12, 31, 20);

/// Every day of [year], its Fajr minute the day of the month (so each day
/// can be told from the next) and its hour from [fajrHour].
Timetable _year(
  int year, {
  int fajrHour = 6,
  String source = 'london-unified',
}) {
  String two(int number) => '$number'.padLeft(2, '0');
  return Timetable(
    sourceId: source,
    sourceName: 'London Unified Prayer Timetable',
    timeZone: 'Europe/London',
    days: {
      for (
        var day = DateTime.utc(year);
        day.year == year;
        day = day.add(const Duration(days: 1))
      )
        day.toIso8601String().substring(0, 10): DayTimes(
          start: {
            Prayer.fajr: '${two(fajrHour)}:${two(day.day)}',
            Prayer.sunrise: '08:03',
            Prayer.dhuhr: '12:09',
            Prayer.asr: '13:45',
            Prayer.maghrib: '16:04',
            Prayer.isha: '17:41',
          },
          asrHanafi: '14:20',
        ),
    },
  );
}

/// Loads like the app: the year of [now] (Fajr in 2027 is at 5, not 6).
Future<ResolvedTimes> _load(Object? _, DateTime now) async => (
  timetable: _year(now.year, fajrHour: now.year == 2027 ? 5 : 6),
  place: london,
  at: london.point,
);

Future<void> _open(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Future<ResolvedTimes> Function(Object?, DateTime) load = _load,
  AsrMethod asr = AsrMethod.standard,
  bool phoneIs24Hour = false,
  Size screen = const Size(411, 960),
  DateTime? now,
}) async {
  await pumpHome(
    tester,
    now: now ?? _newYearsEve,
    loadTimes: load,
    locale: locale,
    asr: asr,
    phoneIs24Hour: phoneIs24Hour,
    screen: screen,
    theme: appTheme(AppColour.valley, Brightness.light),
  );
  await tester.tap(
    find.byTooltip(locale.languageCode == 'ar' ? 'التقويم' : 'Calendar'),
  );
  await tester.pump(); // opens it, and asks for the year it lacks
  await tester.pump(); // that year has come
}

Finder _inTab(Finder finder) =>
    find.descendant(of: find.byType(CalendarTab), matching: finder);

/// A day's square, by what screen readers hear.
Finder _day(String label) => _inTab(find.bySemanticsLabel(label));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(); // what was there before has gone
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('opens on this Hijri month, with today chosen and its times', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);

    expect(find.text('Rajab 1448'), findsOneWidget);
    expect(find.text('December 2026 to January 2027'), findsOneWidget);
    expect(find.text('Thursday, 22 Rajab'), findsOneWidget);
    expect(find.text('6:31'), findsOneWidget); // Fajr on the 31st
    expect(
      tester.getSemantics(_day('Thursday 31 December 2026, 22 Rajab')),
      isSemantics(isSelected: true, isButton: true),
    );
    semantics.dispose();
  });

  testWidgets('looks up at the sky, as the Qibla tab does', (tester) async {
    await _open(tester);
    await tester.pump(const Duration(seconds: 1));

    expect(tester.widget<SkyPainting>(find.byType(SkyPainting)).lookUp, 1);
    expect(tester.widget<CalendarTab>(find.byType(CalendarTab)).onSky, isTrue);
  });

  testWidgets('starts the week on Sunday: 1 Rajab stands under Thursday', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);

    final first = tester.getCenter(_day('Thursday 10 December 2026, 1 Rajab'));
    expect(first.dx, closeTo(tester.getCenter(find.text('Thu')).dx, 0.5));
    expect(
      tester.getCenter(find.text('Sun')).dx,
      lessThan(tester.getCenter(find.text('Mon')).dx),
    );
    semantics.dispose();
  });

  testWidgets('tapping a day shows its times, in the next year too', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    await _tap(tester, _day('Tuesday 5 January 2027, 27 Rajab'));

    expect(find.text('Tuesday, 27 Rajab'), findsOneWidget);
    expect(find.text('5:05'), findsOneWidget); // from 2027's own timetable
    semantics.dispose();
  });

  testWidgets('steps through the months, and names the marked days', (
    tester,
  ) async {
    await _open(tester);
    await _tap(tester, find.byTooltip('Next month'));
    expect(find.text("Sha'ban 1448"), findsOneWidget);
    expect(find.text('January to February 2027'), findsOneWidget);

    await _tap(tester, find.byTooltip('Next month'));
    expect(find.text('Ramadan 1448'), findsOneWidget);
    // Its first day is chosen, and is the start of Ramadan.
    expect(find.text('Monday, 1 Ramadan'), findsOneWidget);
    expect(find.text('First day of Ramadan'), findsOneWidget);
    expect(find.text('5:08'), findsOneWidget);

    await _tap(tester, find.byTooltip('Previous month'));
    await _tap(tester, find.byTooltip('Previous month'));
    // Back on this month, so back on today.
    expect(find.text('Thursday, 22 Rajab'), findsOneWidget);
    expect(find.text('First day of Ramadan'), findsNothing);
  });

  for (final (language, weekday, drag, next) in [
    ('en', 'Thu', -200.0, "Sha'ban 1448"),
    ('ar', 'خميس', 200.0, 'شعبان ١٤٤٨'), // the other way round
  ]) {
    testWidgets('a swipe turns the month ($language)', (tester) async {
      await _open(tester, locale: Locale(language));
      await tester.fling(find.text(weekday), Offset(drag, 0), 1000);
      await tester.pump();

      expect(find.text(next), findsOneWidget);
    });
  }

  testWidgets('stops at the last month whose dates are checked', (
    tester,
  ) async {
    await _open(tester, now: DateTime.utc(2029, 7, 1, 12)); // Safar 1451

    final next = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Next month'),
        matching: find.byType(IconButton),
      ),
    );
    expect(next.onPressed, isNull);
    await tester.fling(find.text('Thu'), const Offset(-200, 0), 1000);
    await tester.pump();
    expect(find.text('Safar 1451'), findsOneWidget);
  });

  testWidgets('the list button swaps the calendar for the timetable and back', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    await _tap(tester, find.byTooltip('Monthly timetable'));

    expect(find.text('Rajab 1448'), findsOneWidget);
    expect(find.text('Thursday, 22 Rajab'), findsNothing);
    // Opens with today in view.
    expect(find.text('31 Dec'), findsOneWidget);
    expect(find.text('6:31'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Thursday 31 December 2026, 22 Rajab, Fajr 6:31 AM, '
        'Sunrise 8:03 AM, Dhuhr 12:09 PM, Asr 1:45 PM, Maghrib 4:04 PM, '
        'Isha 5:41 PM',
      ),
      findsOneWidget,
    );

    await _tap(tester, find.byTooltip('Month view'));
    expect(find.text('Thursday, 22 Rajab'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the timetable is a short card: about ten days, and the rest '
      'a scroll away', (tester) async {
    await _open(tester);
    final name = tester.getCenter(find.text('Rajab 1448'));
    await _tap(tester, find.byTooltip('Monthly timetable'));

    // The month's name stays where it was.
    expect(tester.getCenter(find.text('Rajab 1448')), name);
    final list = find.byType(ListView);
    expect(tester.getSize(list).height / 38, inInclusiveRange(10, 11));
    expect(
      tester.getRect(find.text('31 Dec')).bottom,
      lessThan(tester.getRect(list).bottom),
    );

    await tester.drag(list, const Offset(0, -600));
    await tester.pump();
    expect(find.text('8 Jan').hitTestable(), findsOneWidget); // 30 Rajab
    expect(find.text('27 Dec').hitTestable(), findsNothing); // was the top
  });

  testWidgets('the timetable stays open from month to month', (tester) async {
    await _open(tester);
    await _tap(tester, find.byTooltip('Monthly timetable'));
    await _tap(tester, find.byTooltip('Next month'));

    expect(find.text("Sha'ban 1448"), findsOneWidget);
    expect(find.text('9 Jan'), findsOneWidget); // 1 Sha'ban, from the top
    expect(find.text('5:09'), findsOneWidget);
  });

  testWidgets('follows the Asr choice and the 24 hour clock', (tester) async {
    await _open(tester, asr: AsrMethod.hanafi, phoneIs24Hour: true);

    expect(find.text('14:20'), findsOneWidget);
    expect(find.text('06:31'), findsOneWidget);
  });

  testWidgets('says so when a day has no times, and never mixes in times '
      'from another source', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(
      tester,
      load: (_, now) async => (
        timetable: now.year == 2026
            ? _year(2026)
            : _year(now.year, source: 'calculated-muslimWorldLeague'),
        place: london,
        at: london.point,
      ),
    );
    await _tap(tester, _day('Tuesday 5 January 2027, 27 Rajab'));
    expect(find.text('No times for this day'), findsOneWidget);
    expect(find.text('6:05'), findsNothing);

    await _tap(tester, find.byTooltip('Next month')); // all in 2027
    await _tap(tester, find.byTooltip('Monthly timetable'));
    expect(find.text('No times for this month'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('keeps the calendar when another year fails to load, and asks '
      'again on coming back', (tester) async {
    var asked = 0;
    await _open(
      tester,
      load: (place, now) async {
        if (now.year == 2026) return _load(place, now);
        asked++;
        throw const LocationUnavailable();
      },
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Rajab 1448'), findsOneWidget);
    expect(find.text('6:31'), findsOneWidget);
    expect(asked, 1);

    await _tap(tester, find.byTooltip('Next month'));
    expect(asked, 2);
  });

  testWidgets('waits quietly while another year loads', (tester) async {
    final later = Completer<ResolvedTimes>();
    await _open(
      tester,
      load: (place, now) => now.year == 2026 ? _load(place, now) : later.future,
    );
    await _tap(tester, find.byTooltip('Next month'));
    expect(find.text('No times for this day'), findsNothing);

    later.complete(await _load(null, DateTime.utc(2027, 7)));
    await tester.pump();
    await tester.pump();
    expect(find.text('5:09'), findsOneWidget);
  });

  testWidgets('leaving while a year loads is harmless', (tester) async {
    final later = Completer<ResolvedTimes>();
    await _open(
      tester,
      load: (place, now) => now.year == 2026 ? _load(place, now) : later.future,
    );
    await tester.tap(find.byTooltip('Times'));
    await tester.pump();
    later.complete(await _load(null, DateTime.utc(2027, 7)));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('in Arabic: its words, its numerals, right to left', (
    tester,
  ) async {
    await _open(tester, locale: const Locale('ar'));

    expect(find.text('رجب ١٤٤٨'), findsOneWidget);
    expect(find.text('ديسمبر ٢٠٢٦ إلى يناير ٢٠٢٧'), findsOneWidget);
    expect(find.text('الخميس، ٢٢ رجب'), findsOneWidget);
    expect(find.text('٦:٣١'), findsOneWidget);
    expect(
      tester.getCenter(find.text('أحد')).dx,
      greaterThan(tester.getCenter(find.text('اثنين')).dx),
    );

    await _tap(tester, find.byTooltip('جدول الشهر'));
    expect(find.text('٣١ ديسمبر'), findsOneWidget);
  });

  for (final (name, screen, scale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('a short window', const Size(411, 330), 1.0), // split screen
    ('large text', const Size(411, 960), 2.0),
    ('a tablet', const Size(800, 1280), 1.0),
  ]) {
    for (final language in ['ar', 'en']) {
      testWidgets('nothing runs off $name ($language)', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _open(tester, locale: Locale(language), screen: screen);
        expect(tester.takeException(), isNull);

        final (list, next) = language == 'ar'
            ? ('جدول الشهر', 'الشهر التالي')
            : ('Monthly timetable', 'Next month');
        await _tap(tester, find.byTooltip(next));
        await _tap(tester, find.byTooltip(next)); // Ramadan begins
        expect(tester.takeException(), isNull);
        await _tap(tester, find.byTooltip(list));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('without a location, asks for a place', (tester) async {
    await _open(
      tester,
      load: (_, _) async => throw const LocationUnavailable(),
    );

    expect(find.byType(CalendarTab), findsNothing);
    expect(find.text('Choose a place'), findsOneWidget);
  });
}
