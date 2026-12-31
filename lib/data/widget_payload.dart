/// What the home-screen widgets show, saved by the app so the widgets stay
/// right with the app closed. Pure Dart, so it can be tested without a phone.
library;

import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/adjusted_timetable.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/hijri_month.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';

/// How many days of times the widgets keep: a month without the app.
const widgetDays = 30;

/// The payload's format. The widget ignores any other version.
const widgetPayloadVersion = 2;

/// Everything the widgets show for the next [widgetDays] days of [times]:
/// ready-made text in [text]'s language, and each moment in milliseconds
/// since 1970 (UTC), so the widget needs no time-zone rules of its own.
Map<String, Object> widgetPayload({
  required ResolvedTimes times,
  required DateTime now,
  required AsrMethod asr,
  required AppLocalizations text,
  Set<Prayer> hidden = const {},
  ClockFormat clock = ClockFormat.phone,
  WidgetLooks looks = const {},
}) {
  final timetable = times.timetable;
  final zone = tz.getLocation(timetable.timeZone);
  // One date more than shown: each day ends where the next one begins.
  final dates = datesFrom(zone, now, widgetDays + 1);
  return {
    'v': widgetPayloadVersion,
    'rtl': Bidi.isRtlLanguage(text.localeName),
    // For the phone's AM/PM words in 12-hour time.
    'lang': text.localeName,
    'place': times.place?.nameFor(text.localeName) ?? text.yourLocation,
    // The widgets' mark, kept under its old name: only times the user moved
    // say so now ("Adjusted"); calculated times carry no mark.
    'calculated': isAdjusted(timetable) ? text.adjustedMark : '',
    'openApp': text.widgetOpenApp,
    // Display choices, left out when they are the defaults. With no
    // 'is24Hour', the widget follows the phone's own setting at each redraw.
    'is24Hour': ?clock.forced24Hour,
    // The drawn widgets' choices from the widget editor. The first six
    // widgets keep their own teal.
    if (looks.isNotEmpty)
      'looks': {
        for (final MapEntry(:key, :value) in looks.entries) key.name: value,
      },
    'weekdays': weekdayNames(text.localeName),
    'days': [
      for (var i = 0; i < widgetDays; i++)
        if (timetable.days[dates[i]] case final day?)
          _day(zone, dates[i], dates[i + 1], day, asr, text, hidden),
    ],
  };
}

/// One day: when it starts and ends, its two dates, and its six times.
Map<String, Object> _day(
  tz.Location zone,
  String date,
  String nextDate,
  DayTimes day,
  AsrMethod asr,
  AppLocalizations text,
  Set<Prayer> hidden,
) {
  final calendarDate = DateTime.parse(date);
  // The same Umm al-Qura date the app shows, with a short month name.
  final hijri = HijriCalendar.fromDate(calendarDate);
  final month = HijriMonth(hijri.hYear, hijri.hMonth);
  String digits(int number) => localDigits('$number', text.localeName);
  return {
    'start': _ms(zone, date, '00:00'),
    'end': _ms(zone, nextDate, '00:00'),
    // In the same numerals as the widget's times (WidgetTime.kt).
    'date': shortDate(calendarDate, text.localeName),
    'hijri': localDigits(
      '${hijri.hDay} ${text.hijriMonthShort('m${hijri.hMonth}')}',
      text.localeName,
    ),
    // For the drawn widgets (WidgetArt.kt).
    'longDate': localDate('EEE d MMMM', calendarDate, text.localeName),
    'hijriDate': {
      'day': hijri.hDay,
      'dayText': digits(hijri.hDay),
      'month': text.hijriMonth('m${month.month}'),
      'year': digits(month.year),
      'length': month.length,
      'startsOn': month.date(1).weekday % DateTime.daysPerWeek, // Sunday 0
    },
    'ramadan': {
      'title': text.hijriMonth('m$_ramadan'),
      'detail': localDigits(
        _ramadanDetail(calendarDate, text),
        text.localeName,
      ),
    },
    'rows': [
      for (final prayer in Prayer.values)
        if (day.startOf(prayer, asr) case final time?)
          {
            'name': prayerName(text, prayer),
            'time': time,
            'at': _ms(zone, date, time),
            'counts': countdownPrayers.contains(prayer),
            'slot': prayer.index,
            // Kept, not dropped: the widget hides its column, so the strip's
            // icons stay with their prayers.
            if (hidden.contains(prayer)) 'hidden': true,
          },
    ],
  };
}

const _ramadan = 9;

/// "in 39 days", or "day 5" during Ramadan.
String _ramadanDetail(DateTime date, AppLocalizations text) {
  final month = HijriMonth.of(date);
  if (month.month == _ramadan) return text.ramadanDay(month.dayOf(date)!);
  final year = month.month < _ramadan ? month.year : month.year + 1;
  final first = HijriMonth(year, _ramadan).date(1);
  // In UTC, where every day has 24 hours.
  return text.ramadanIn(
    DateTime.utc(
      first.year,
      first.month,
      first.day,
    ).difference(DateTime.utc(date.year, date.month, date.day)).inDays,
  );
}

int _ms(tz.Location zone, String date, String time) =>
    momentOf(zone, date, time).millisecondsSinceEpoch;
