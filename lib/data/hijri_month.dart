/// The Hijri calendar's months, by Umm al-Qura, Saudi Arabia's official
/// calendar, as the user chose: no moon sighting setting.
library;

import 'package:hijri/hijri_calendar.dart';

/// The days marked on the calendar: the user's own choice of them.
enum Occasion { ramadan, eidAlFitr, eidAlAdha }

/// The months whose dates were checked against a second Umm al-Qura calendar
/// (Java's): Rajab 1446 to Safar 1451, 1 January 2025 to 12 July 2029.
/// shortcut: the two differ after that; check ummulqura.org.sa again before
/// July 2029 and move the last month on (see docs/sources.md).
const _firstChecked = HijriMonth(1446, 7);
const _lastChecked = HijriMonth(1451, 2);

/// One month of the Hijri calendar, such as Rajab 1448 (1448, 7).
class HijriMonth {
  const HijriMonth(this.year, this.month);

  /// The month [date] is in.
  factory HijriMonth.of(DateTime date) {
    final hijri = HijriCalendar.fromDate(date);
    return HijriMonth(hijri.hYear, hijri.hMonth);
  }

  final int year;

  /// 1 (Muharram) to 12 (Dhu al-Hijjah).
  final int month;

  /// 29 or 30 days.
  int get length => HijriCalendar().getDaysInMonth(year, month);

  /// The Gregorian date of this month's [day].
  DateTime date(int day) {
    final first = HijriCalendar().hijriToGregorian(year, month, 1);
    return DateTime(first.year, first.month, first.day + day - 1);
  }

  /// Which day of this month [date] is, or null if it is in another.
  int? dayOf(DateTime date) {
    final hijri = HijriCalendar.fromDate(date);
    return hijri.hYear == year && hijri.hMonth == month ? hijri.hDay : null;
  }

  /// What [day] is marked for, if anything.
  Occasion? occasionOn(int day) => switch ((month, day)) {
    (9, 1) => Occasion.ramadan,
    (10, 1) => Occasion.eidAlFitr,
    (12, 10) => Occasion.eidAlAdha,
    _ => null,
  };

  /// The months either side, or null beyond the checked ones.
  HijriMonth? get next => _count < _lastChecked._count ? _moved(1) : null;
  HijriMonth? get previous => _count > _firstChecked._count ? _moved(-1) : null;

  /// Months counted from the calendar's start.
  int get _count => year * 12 + month - 1;

  HijriMonth _moved(int months) {
    final count = _count + months;
    return HijriMonth(count ~/ 12, count % 12 + 1);
  }

  @override
  bool operator ==(Object other) =>
      other is HijriMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);
}
