/// Fajr and Isha in short summer nights, as two Russian muftiates' own tables
/// have them. They don't publish the rules: we worked them out from the
/// tables (see docs/sources.md).
library;

// Prefixed, because the library has its own Prayer and CalculationMethod.
import 'package:adhan_dart/adhan_dart.dart' as adhan;

typedef Twilight = ({DateTime fajr, DateTime isha});

/// A day's times by the method's angles alone, without added minutes. Where
/// the sun never gets that low, Fajr and Isha are the middle of the night.
typedef TimesOn = adhan.PrayerTimes Function(DateTime date);

typedef SummerRule = Twilight Function(DateTime date, TimesOn on);

/// The Russian Federation Muftiate: Fajr is never before the last 30% of the
/// night, and Isha never after its first 25%, or 30% in June.
Twilight dumRfTwilight(DateTime date, TimesOn on) {
  final today = on(date);
  final night = _nightAfter(date, on);
  final firstFajr = today.sunrise.subtract(night * 0.3);
  final lastIsha = today.sunset.add(night * _dumRfIshaShare(date));
  return (
    fajr: today.fajr.isBefore(firstFajr) ? firstFajr : today.fajr,
    isha: today.isha.isAfter(lastIsha) ? lastIsha : today.isha,
  );
}

/// Rises day by day through May, and falls again through July.
double _dumRfIshaShare(DateTime date) => switch (date.month) {
  DateTime.may => 0.25 + 0.05 * date.day / 31,
  DateTime.june => 0.3,
  DateTime.july => 0.3 - 0.05 * date.day / 31,
  _ => 0.25,
};

/// The Tatarstan Muftiate: the angles while the night gets dark enough for
/// Fajr's, else Fajr 2 hours before sunrise and Isha 90 minutes after sunset.
Twilight tatarstanTwilight(DateTime date, TimesOn on) {
  final today = on(date);
  return (
    fajr: _reachesFajrAngle(date, on)
        ? today.fajr
        : today.sunrise.subtract(const Duration(hours: 2)),
    isha: _reachesFajrAngle(_dayAfter(date), on)
        ? today.isha
        : today.sunset.add(const Duration(minutes: 90)),
  );
}

/// False where [on] had to put Fajr in the middle of the night. A second is
/// allowed for rounding.
bool _reachesFajrAngle(DateTime date, TimesOn on) {
  final today = on(date);
  final halfNight = _nightAfter(date, on) ~/ 2;
  return today.sunrise.difference(today.fajr) <
      halfNight - const Duration(seconds: 1);
}

/// From sunset on [date] to the next sunrise, as the library measures it.
Duration _nightAfter(DateTime date, TimesOn on) =>
    on(_dayAfter(date)).sunrise.difference(on(date).sunset);

DateTime _dayAfter(DateTime date) => date.add(const Duration(days: 1));
