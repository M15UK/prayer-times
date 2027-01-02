import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/adjusted_timetable.dart';
import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/data/widget_payload.dart';
import 'package:prayer_times/l10n/app_localizations.dart';

import 'sample_places.dart';
import 'sample_timetable.dart';

/// The payload both widget tests share: the Android widget's test reads
/// this same file, so the two sides can't drift apart.
const widgetPayloadFixture = 'test/unit/data/widget_payload_fixture.json';

/// The same payload with every display choice set (sunrise hidden, 12-hour
/// time), also read by the Android widget's test.
const widgetPayloadDisplayFixture =
    'test/unit/data/widget_payload_display_fixture.json';

void main() {
  setUpAll(() async {
    tzdata.initializeTimeZones();
    // The app's screen loads these with its translations; tests load them here.
    await initializeDateFormatting();
  });

  final english = lookupAppLocalizations(const Locale('en'));
  final arabic = lookupAppLocalizations(const Locale('ar'));
  final lunchtime = DateTime.utc(2026, 10, 25, 12, 9);

  /// The rows of the first day in [payload].
  List<Map<String, Object?>> firstRows(Map<String, Object> payload) =>
      ((payload['days']! as List).first as Map)['rows']
          as List<Map<String, Object?>>;

  test('matches the shared fixture: every row of each day the timetable '
      'has, including prayers already past', () {
    final payload = widgetPayload(
      times: (timetable: sampleTimetable(), place: london, at: london.point),
      now: lunchtime,
      asr: AsrMethod.standard,
      text: english,
    );

    expect(
      jsonDecode(jsonEncode(payload)),
      jsonDecode(File(widgetPayloadFixture).readAsStringSync()),
    );
  });

  test('marks hidden times and a chosen clock, as in the second shared '
      'fixture', () {
    final payload = widgetPayload(
      times: (timetable: sampleTimetable(), place: london, at: london.point),
      now: lunchtime,
      asr: AsrMethod.standard,
      text: english,
      hidden: {Prayer.sunrise},
      clock: ClockFormat.twelveHour,
      looks: {
        HomeWidget.strip: HomeWidget.strip.setup.withLook(lookGlass),
        HomeWidget.ring: const WidgetSetup('#2F62A0', {WidgetPart.timer}),
        HomeWidget.prayerStrip: HomeWidget.prayerStrip.setup.withSize(85),
      },
    );

    expect(
      jsonDecode(jsonEncode(payload)),
      jsonDecode(File(widgetPayloadDisplayFixture).readAsStringSync()),
    );
  });

  test('uses the Hanafi Asr time when chosen', () {
    final payload = widgetPayload(
      times: (timetable: sampleTimetable(), place: london, at: london.point),
      now: lunchtime,
      asr: AsrMethod.hanafi,
      text: english,
    );

    expect(firstRows(payload)[3], {
      'name': 'Asr',
      'time': '14:57',
      'at': DateTime.utc(2026, 10, 25, 14, 57).millisecondsSinceEpoch,
      'counts': true,
      'slot': 3,
    });
  });

  /// What the Ramadan widget says at London's midday on a date.
  Map<String, Object?> ramadanOn(
    int year,
    int month,
    int day, [
    AppLocalizations? text,
  ]) {
    final payload = widgetPayload(
      times: (
        timetable: calculateTimetable(
          latitude: london.point.latitude,
          longitude: london.point.longitude,
          timeZone: 'Europe/London',
          year: year,
          method: CalculatedMethod.muslimWorldLeague,
        ),
        place: london,
        at: london.point,
      ),
      now: DateTime.utc(year, month, day, 12),
      asr: AsrMethod.standard,
      text: text ?? english,
    );
    return ((payload['days']! as List).first as Map)['ramadan']
        as Map<String, Object?>;
  }

  test('counts the days to Ramadan, then its days, then to the next one', () {
    expect(ramadanOn(2027, 2, 6)['detail'], 'in 2 days');
    expect(ramadanOn(2027, 2, 7)['detail'], 'tomorrow');
    expect(ramadanOn(2027, 2, 8)['detail'], 'day 1');
    expect(ramadanOn(2027, 3, 8)['detail'], 'day 29');
    expect(ramadanOn(2027, 3, 9)['detail'], 'in 325 days'); // Eid al-Fitr
  });

  test('says the way to Ramadan as Arabic counts days', () {
    expect(ramadanOn(2027, 1, 1, arabic), {
      'title': 'رمضان',
      'detail': 'بعد ٣٨ يوما',
    });
    expect(ramadanOn(2027, 2, 1, arabic)['detail'], 'بعد ٧ أيام');
    expect(ramadanOn(2027, 2, 6, arabic)['detail'], 'بعد يومين');
    expect(ramadanOn(2027, 2, 7, arabic)['detail'], 'غدا');
  });

  test('marks adjusted times too', () {
    final payload = widgetPayload(
      times: (
        timetable: adjustTimetable(sampleTimetable(), const {Prayer.fajr: 2}),
        place: london,
        at: london.point,
      ),
      now: lunchtime,
      asr: AsrMethod.standard,
      text: english,
    );

    expect(payload['calculated'], 'Adjusted');
  });

  test('marks calculated times that are adjusted only as adjusted', () {
    final calculated = calculateTimetable(
      latitude: 53.4808,
      longitude: -2.2426,
      timeZone: 'Europe/London',
      year: 2026,
      method: CalculatedMethod.muslimWorldLeague,
    );

    final payload = widgetPayload(
      times: (
        timetable: adjustTimetable(calculated, const {Prayer.fajr: 2}),
        place: null,
        at: london.point,
      ),
      now: lunchtime,
      asr: AsrMethod.standard,
      text: english,
    );

    expect(payload['calculated'], 'Adjusted');
  });

  test('names your own location for calculated times, with no mark, and '
      'covers $widgetDays days', () {
    final calculated = calculateTimetable(
      latitude: 53.4808,
      longitude: -2.2426,
      timeZone: 'Europe/London',
      year: 2026,
      method: CalculatedMethod.muslimWorldLeague,
    );

    final payload = widgetPayload(
      times: (timetable: calculated, place: null, at: london.point),
      now: lunchtime,
      asr: AsrMethod.standard,
      text: english,
    );

    expect(payload['place'], 'Your location');
    expect(payload['calculated'], '');
    expect(payload['days'], hasLength(widgetDays));
  });

  group('day boundaries', () {
    // A full calculated year for London. Late: built inside a test, once the
    // time zones are loaded.
    late final calculatedLondon = calculateTimetable(
      latitude: 51.5072,
      longitude: -0.1276,
      timeZone: 'Europe/London',
      year: 2026,
      method: CalculatedMethod.muslimWorldLeague,
    );

    List<Map<String, Object?>> daysFrom(DateTime now) =>
        widgetPayload(
              times: (
                timetable: calculatedLondon,
                place: null,
                at: london.point,
              ),
              now: now,
              asr: AsrMethod.standard,
              text: english,
            )['days']!
            as List<Map<String, Object?>>;

    test('the day the clocks go forward is 23 hours long', () {
      final springDay = daysFrom(DateTime.utc(2026, 3, 29, 12)).first;

      expect(
        (springDay['end']! as int) - (springDay['start']! as int),
        const Duration(hours: 23).inMilliseconds,
      );
    });

    test("stops at the end of the timetable's year, ending at midnight on "
        'New Year', () {
      final days = daysFrom(DateTime.utc(2026, 12, 28, 12));

      expect(days, hasLength(4));
      expect(days.last['end'], DateTime.utc(2027, 1, 1).millisecondsSinceEpoch);
    });
  });

  test('speaks Arabic, right to left, with the Arabic place name', () {
    final payload = widgetPayload(
      times: (
        timetable: sampleSaudiTimetable(),
        place: riyadh,
        at: riyadh.point,
      ),
      now: DateTime.utc(2026, 10, 25, 9),
      asr: AsrMethod.standard,
      text: arabic,
    );

    final today = (payload['days']! as List).first as Map;
    expect(payload['rtl'], isTrue);
    expect(payload['lang'], 'ar');
    expect(payload['place'], 'الرياض');
    expect(payload['calculated'], '');
    expect(payload['openApp'], 'افتح التطبيق لتحديث المواقيت');
    // Arabic numerals, as in the app.
    expect(today['date'], contains('٢٥ أكتوبر'));
    expect(today['hijri'], '١٤ جمادى الأولى');
    expect(firstRows(payload).first['name'], 'الفجر');
  });
}
