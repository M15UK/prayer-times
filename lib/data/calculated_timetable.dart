/// Prayer times calculated on the phone, for places without an official
/// timetable. The app always labels these as calculated.
library;

// Prefixed, because the library has its own Prayer and CalculationMethod.
import 'package:adhan_dart/adhan_dart.dart' as adhan;
import 'package:hijri/hijri_calendar.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/summer_twilight.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/umm_al_qura.dart';

/// The calculation methods the user can choose: the adhan library's Sunni
/// methods (its two Shia ones, Tehran and Jafari, are left out), the ones in
/// [unconfirmedAngles], plus the user's own angles. Never rename one: the
/// name is saved, and is part of a calculated timetable's sourceId.
enum CalculatedMethod {
  algerian,
  chechnya,
  dubai,
  egyptian,
  france,
  gulfRegion,
  indonesian,
  iraqSunniEndowment,
  jakim,
  jordan,
  karachi,
  kurdistan,
  kuwait,
  moonsightingCommittee,
  morocco,

  /// What "Automatic" uses where it does not know the country's own method.
  muslimWorldLeague,
  northAmerica,
  portugal,
  qatar,
  russia,
  russiaDumRf,
  singapore,
  tatarstan,
  tunisia,
  turkishCalendar,
  turkiye,

  /// Saudi Arabia's official standard, and what "Automatic" uses there.
  /// Matches ummulqura.org.sa within a minute on every day of 2026 (see
  /// docs/sources.md).
  ummAlQura,

  /// The user's own [MethodAngles].
  custom,
}

/// Methods whose angles come from other prayer apps and research papers, not
/// from the organisation itself, so the method list labels them (see
/// docs/sources.md). The user chose to offer them anyway.
const unconfirmedAngles = {
  CalculatedMethod.jakim,
  CalculatedMethod.iraqSunniEndowment,
  CalculatedMethod.turkishCalendar,
  CalculatedMethod.kurdistan,
  CalculatedMethod.tatarstan,
  CalculatedMethod.russiaDumRf,
  CalculatedMethod.chechnya,
};

/// The sun's angles below the horizon that set Fajr, Maghrib and Isha.
typedef MethodAngles = ({
  double fajrAngle,
  double ishaAngle,

  /// Isha this many minutes after sunset instead of by [ishaAngle] (null:
  /// by angle).
  int? ishaMinutes,

  /// Maghrib when the sun is this far below the horizon (null: at sunset).
  double? maghribAngle,
});

/// Changed copies of a set of angles (records can't be changed in place).
extension MethodAnglesCopies on MethodAngles {
  MethodAngles withFajrAngle(double angle) => (
    fajrAngle: angle,
    ishaAngle: ishaAngle,
    ishaMinutes: ishaMinutes,
    maghribAngle: maghribAngle,
  );

  MethodAngles withIshaAngle(double angle) => (
    fajrAngle: fajrAngle,
    ishaAngle: angle,
    ishaMinutes: ishaMinutes,
    maghribAngle: maghribAngle,
  );

  /// Null: Isha by angle again.
  MethodAngles withIshaMinutes(int? minutes) => (
    fajrAngle: fajrAngle,
    ishaAngle: ishaAngle,
    ishaMinutes: minutes,
    maghribAngle: maghribAngle,
  );

  /// Null: Maghrib at sunset again.
  MethodAngles withMaghribAngle(double? angle) => (
    fajrAngle: fajrAngle,
    ishaAngle: ishaAngle,
    ishaMinutes: ishaMinutes,
    maghribAngle: angle,
  );
}

/// Where the Custom method starts: the Muslim World League's angles.
const MethodAngles defaultCustomAngles = (
  fajrAngle: 18,
  ishaAngle: 17,
  ishaMinutes: null,
  maghribAngle: null,
);

/// How Fajr and Isha are found where the sky never gets dark enough for
/// their angles (e.g. UK summers).
enum HighLatitude {
  /// The seventh of the night beyond 48° north or south, the middle of the
  /// night nearer the equator (as decided in Step 1). Some methods have
  /// their own rule: see [_ownSummerRules].
  automatic,
  middleOfTheNight,
  seventhOfTheNight,
  twilightAngle,
}

/// Thrown when a method gives no sensible times for a place: inside the
/// polar circles, or where in summer Isha would fall after midnight (from
/// about 61° latitude, e.g. Trondheim or Anchorage).
class CalculationUnavailable implements Exception {
  const CalculationUnavailable(this.message);

  final String message;

  @override
  String toString() => 'CalculationUnavailable: $message';
}

/// Marks a calculated timetable's sourceId, e.g. "calculated-ummAlQura".
const _calculatedPrefix = 'calculated-';

/// Beyond the polar circles the sun can stay up, or down, all day.
const _polarCircle = 66.5;

/// Where [HighLatitude.automatic] starts to use the seventh of the night.
const _shortNightsFrom = 48.0;

/// Methods whose own tables don't follow the seventh of the night there,
/// which is an hour or more out in summer (docs/sources.md). Null: they
/// follow the twilight angle.
const Map<CalculatedMethod, SummerRule?> _ownSummerRules = {
  CalculatedMethod.russiaDumRf: dumRfTwilight,
  CalculatedMethod.tatarstan: tatarstanTwilight,
  CalculatedMethod.turkishCalendar: null,
};

/// True for any calculated timetable, even one from a method this version
/// does not know, so it is always labelled as calculated.
bool isCalculated(Timetable timetable) =>
    timetable.sourceId.startsWith(_calculatedPrefix);

/// The method [timetable] was calculated with, or null if it is official or
/// the method is unknown.
CalculatedMethod? calculatedMethodOf(Timetable timetable) =>
    isCalculated(timetable)
    ? CalculatedMethod.values.asNameMap()[timetable.sourceId.substring(
        _calculatedPrefix.length,
      )]
    : null;

/// A whole [year] of times for the place at [latitude], [longitude], as
/// local clock times in [timeZone].
///
/// Rounded the cautious way, as the official Umm al-Qura timetable is:
/// prayers up to the next minute (never too early), sunrise down (Fajr
/// never seems to last longer than it does).
///
/// [custom] is used only by [CalculatedMethod.custom].
///
/// Throws [CalculationUnavailable] where the method breaks down, rather than
/// return times that cannot be right.
Timetable calculateTimetable({
  required double latitude,
  required double longitude,
  required String timeZone,
  required int year,
  required CalculatedMethod method,
  MethodAngles custom = defaultCustomAngles,
  HighLatitude highLatitude = HighLatitude.automatic,
}) {
  if (latitude.abs() > _polarCircle) {
    throw CalculationUnavailable('$latitude° is inside a polar circle');
  }
  Timetable by(HighLatitude rule, [SummerRule? summerRule]) => _calculateYear(
    coordinates: adhan.Coordinates(latitude, longitude),
    timeZone: timeZone,
    year: year,
    method: method,
    custom: custom,
    highLatitude: rule,
    summerRule: summerRule,
  );
  if (highLatitude == HighLatitude.automatic &&
      latitude.abs() > _shortNightsFrom &&
      _ownSummerRules.containsKey(method)) {
    for (final summerRule in {_ownSummerRules[method], null}) {
      try {
        return by(HighLatitude.twilightAngle, summerRule);
      } on CalculationUnavailable {
        // Isha would pass midnight (e.g. Paris in June): the next rule, and
        // last the seventh of the night below, still give times.
      }
    }
  }
  return by(highLatitude);
}

Timetable _calculateYear({
  required adhan.Coordinates coordinates,
  required String timeZone,
  required int year,
  required CalculatedMethod method,
  required MethodAngles custom,
  required HighLatitude highLatitude,
  required SummerRule? summerRule,
}) {
  final zone = tz.getLocation(timeZone);
  final standard = _parameters(
    method,
    custom,
  ).copyWith(highLatitudeRule: _highLatitudeRule(highLatitude, coordinates));
  final hanafi = standard.copyWith(madhab: adhan.Madhab.hanafi);
  // Outside its own country, Umm al-Qura is only a set of angles.
  final asInSaudiArabia =
      method == CalculatedMethod.ummAlQura && timeZone == 'Asia/Riyadh';
  return Timetable(
    sourceId: '$_calculatedPrefix${method.name}',
    // English fallback only: the app shows a translated "calculated" label.
    sourceName: 'Calculated (${method.name})',
    timeZone: timeZone,
    days: {
      for (
        var date = DateTime.utc(year);
        date.year == year;
        date = date.add(const Duration(days: 1))
      )
        isoDate(date): asInSaudiArabia
            ? _ummAlQuraDay(date, coordinates, zone)
            : _calculateDay(
                date,
                coordinates: coordinates,
                zone: zone,
                standard: standard,
                hanafi: hanafi,
                longerRamadanIsha: method == CalculatedMethod.ummAlQura,
                summerRule: summerRule,
              ),
    },
  );
}

DayTimes _calculateDay(
  DateTime date, {
  required adhan.Coordinates coordinates,
  required tz.Location zone,
  required adhan.CalculationParameters standard,
  required adhan.CalculationParameters hanafi,
  required bool longerRamadanIsha,
  required SummerRule? summerRule,
}) {
  adhan.PrayerTimes timesWith(
    adhan.CalculationParameters parameters, [
    DateTime? on,
  ]) => adhan.PrayerTimes(
    coordinates: coordinates,
    date: on ?? date,
    calculationParameters: parameters,
    precision: true, // keep the seconds; we round below
  );
  final times = timesWith(standard);
  final byAngles = standard.copyWith(
    highLatitudeRule: adhan.HighLatitudeRule.middleOfTheNight,
    methodAdjustments: const {},
  );
  final twilight =
      summerRule?.call(date, (day) => timesWith(byAngles, day)) ??
      (fajr: times.fajr, isha: times.isha);
  // Tatarstan's table can have Fajr just before midnight, the evening
  // before; a day here starts at midnight.
  final midnight = tz.TZDateTime(zone, date.year, date.month, date.day);
  final fajr = summerRule != null && twilight.fajr.isBefore(midnight)
      ? midnight
      : twilight.fajr;
  // Umm al-Qura: in Ramadan, Isha is 2 hours after Maghrib, not 90 minutes.
  final isha = longerRamadanIsha && HijriCalendar.fromDate(date).hMonth == 9
      ? twilight.isha.add(const Duration(minutes: 30))
      : twilight.isha;
  String up(DateTime moment) => _clockTime(moment, zone, roundUp: true);
  final start = {
    Prayer.fajr: up(fajr),
    Prayer.sunrise: _clockTime(times.sunrise, zone, roundUp: false),
    Prayer.dhuhr: up(times.dhuhr),
    Prayer.asr: up(times.asr),
    Prayer.maghrib: up(times.maghrib),
    Prayer.isha: up(isha),
  };
  // E.g. an Isha after midnight ("00:00") would come before Maghrib.
  if (!startTimesInOrder(start)) {
    throw CalculationUnavailable('${isoDate(date)}: out of order: $start');
  }
  return DayTimes(start: start, asrHanafi: up(timesWith(hanafi).asr));
}

/// A day in Saudi Arabia, as the official Umm al-Qura timetable works it out.
DayTimes _ummAlQuraDay(
  DateTime date,
  adhan.Coordinates coordinates,
  tz.Location zone,
) {
  final times = ummAlQuraDay(date, coordinates);
  String up(DateTime moment) => _clockTime(moment, zone, roundUp: true);
  return DayTimes(
    start: {
      Prayer.fajr: up(times.fajr),
      Prayer.sunrise: _clockTime(times.sunrise, zone, roundUp: false),
      Prayer.dhuhr: up(times.dhuhr),
      Prayer.asr: up(times.asr),
      Prayer.maghrib: up(times.maghrib),
      Prayer.isha: up(times.maghrib.add(_ummAlQuraIsha(date))),
    },
    asrHanafi: up(times.asrHanafi),
  );
}

/// How long after Maghrib Umm al-Qura's Isha is: longer in Ramadan.
Duration _ummAlQuraIsha(DateTime date) =>
    Duration(minutes: HijriCalendar.fromDate(date).hMonth == 9 ? 120 : 90);

/// [method]'s angles, as the method list shows them.
MethodAngles anglesOf(
  CalculatedMethod method, {
  MethodAngles custom = defaultCustomAngles,
}) {
  final parameters = _parameters(method, custom);
  final ishaMinutes = parameters.ishaInterval ?? 0;
  return (
    fajrAngle: parameters.fajrAngle,
    ishaAngle: parameters.ishaAngle,
    // The library writes "no interval" as 0.
    ishaMinutes: ishaMinutes > 0 ? ishaMinutes : null,
    maghribAngle: parameters.maghribAngle,
  );
}

/// The minutes [method] itself adds to some times (e.g. Dhuhr +1 for the
/// Muslim World League), as the method list shows them.
Map<Prayer, int> methodCorrections(CalculatedMethod method) {
  final byName = Prayer.values.asNameMap();
  return Map.unmodifiable({
    for (final MapEntry(key: prayer, value: minutes) in _parameters(
      method,
      defaultCustomAngles,
    ).methodAdjustments.entries)
      if (minutes != 0) ?byName[prayer.name]: minutes,
  });
}

/// The library's own settings for [method], including its minute
/// corrections (e.g. Dhuhr +1 minute for the Muslim World League). Where the
/// organisation's own tables show it adds other minutes, ours replace them
/// (see docs/sources.md).
adhan.CalculationParameters _parameters(
  CalculatedMethod method,
  MethodAngles custom,
) => switch (method) {
  CalculatedMethod.algerian => adhan.CalculationMethodParameters.algerian(),
  CalculatedMethod.dubai => adhan.CalculationMethodParameters.dubai(),
  CalculatedMethod.egyptian => adhan.CalculationMethodParameters.egyptian(),
  CalculatedMethod.france => adhan.CalculationMethodParameters.france(),
  CalculatedMethod.gulfRegion => adhan.CalculationMethodParameters.gulfRegion(),
  CalculatedMethod.indonesian =>
    adhan.CalculationMethodParameters.indonesian().withMinutes(
      fajr: 2,
      sunrise: -3,
      dhuhr: 3,
      asr: 2,
      maghrib: 2,
      isha: 2,
    ),
  CalculatedMethod.jordan => adhan.CalculationMethodParameters.jordan(),
  CalculatedMethod.karachi => adhan.CalculationMethodParameters.karachi(),
  CalculatedMethod.kuwait => adhan.CalculationMethodParameters.kuwait(),
  CalculatedMethod.moonsightingCommittee =>
    adhan.CalculationMethodParameters.moonsightingCommittee(),
  CalculatedMethod.morocco => adhan.CalculationMethodParameters.morocco(),
  CalculatedMethod.muslimWorldLeague =>
    adhan.CalculationMethodParameters.muslimWorldLeague(),
  CalculatedMethod.northAmerica =>
    adhan.CalculationMethodParameters.northAmerica(),
  CalculatedMethod.portugal =>
    adhan.CalculationMethodParameters.portugal().withMinutes(
      dhuhr: 5,
      maghrib: 3,
      isha: 3,
    ),
  CalculatedMethod.qatar => adhan.CalculationMethodParameters.qatar(),
  CalculatedMethod.russia => adhan.CalculationMethodParameters.russia(),
  CalculatedMethod.singapore => adhan.CalculationMethodParameters.singapore(),
  CalculatedMethod.tunisia =>
    adhan.CalculationMethodParameters.tunisia().withMinutes(
      dhuhr: 7,
      maghrib: 2,
    ),
  CalculatedMethod.turkiye => adhan.CalculationMethodParameters.turkiye(),
  CalculatedMethod.ummAlQura => adhan.CalculationMethodParameters.ummAlQura(),
  CalculatedMethod.jakim => _byAngles(18, 18).withMinutes(dhuhr: 2),
  CalculatedMethod.iraqSunniEndowment => _byAngles(18, 17),
  CalculatedMethod.turkishCalendar => _byAngles(19, 17).withMinutes(
    fajr: -11,
    sunrise: -7,
    dhuhr: 11,
    asr: 11,
    maghrib: 8,
    isha: 11,
  ),
  CalculatedMethod.kurdistan => _byAngles(16, 13),
  CalculatedMethod.tatarstan => _byAngles(18, 15),
  CalculatedMethod.russiaDumRf => _byAngles(
    18,
    15,
  ).withMinutes(sunrise: -5, dhuhr: 5, maghrib: 5),
  CalculatedMethod.chechnya => _byAngles(14.5, 17),
  CalculatedMethod.custom => adhan.CalculationParameters(
    method: adhan.CalculationMethod.other,
    fajrAngle: custom.fajrAngle,
    ishaAngle: custom.ishaAngle,
    ishaInterval: custom.ishaMinutes,
    maghribAngle: custom.maghribAngle,
  ),
};

extension on adhan.CalculationParameters {
  /// These settings with the minutes the organisation adds to each time.
  adhan.CalculationParameters withMinutes({
    int fajr = 0,
    int sunrise = 0,
    int dhuhr = 0,
    int asr = 0,
    int maghrib = 0,
    int isha = 0,
  }) => copyWith(
    methodAdjustments: {
      adhan.Prayer.fajr: fajr,
      adhan.Prayer.sunrise: sunrise,
      adhan.Prayer.dhuhr: dhuhr,
      adhan.Prayer.asr: asr,
      adhan.Prayer.maghrib: maghrib,
      adhan.Prayer.isha: isha,
    },
  );
}

/// A method set only by its Fajr and Isha angles, with no minute changes.
adhan.CalculationParameters _byAngles(double fajr, double isha) =>
    adhan.CalculationParameters(
      method: adhan.CalculationMethod.other,
      fajrAngle: fajr,
      ishaAngle: isha,
    );

adhan.HighLatitudeRule _highLatitudeRule(
  HighLatitude choice,
  adhan.Coordinates coordinates,
) => switch (choice) {
  // The library only checks north, hence abs.
  HighLatitude.automatic => adhan.HighLatitudeRule.recommended(
    adhan.Coordinates(coordinates.latitude.abs(), coordinates.longitude),
  ),
  HighLatitude.middleOfTheNight => adhan.HighLatitudeRule.middleOfTheNight,
  HighLatitude.seventhOfTheNight => adhan.HighLatitudeRule.seventhOfTheNight,
  HighLatitude.twilightAngle => adhan.HighLatitudeRule.twilightAngle,
};

/// "HH:mm" for [moment] in [zone], rounded up to the next whole minute, or
/// down when [roundUp] is false.
String _clockTime(DateTime moment, tz.Location zone, {required bool roundUp}) {
  final local = tz.TZDateTime.from(moment, zone);
  final wholeMinute = local.subtract(
    Duration(
      seconds: local.second,
      milliseconds: local.millisecond,
      microseconds: local.microsecond,
    ),
  );
  final rounded = roundUp && wholeMinute != local
      ? wholeMinute.add(const Duration(minutes: 1))
      : wholeMinute;
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${twoDigits(rounded.hour)}:${twoDigits(rounded.minute)}';
}
