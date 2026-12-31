/// Decides where today's times come from: a chosen place, or the nearest
/// official place to the phone, or a labelled calculation for its position.
library;

import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/adjusted_timetable.dart';
import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/calculation_settings.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/timetable_repository.dart';

/// Thrown in automatic mode when the phone's position isn't available:
/// permission refused, location switched off, or no fix in time.
class LocationUnavailable implements Exception {
  const LocationUnavailable();

  @override
  String toString() => 'LocationUnavailable';
}

/// The times to show, the place they are for (null: the user's own position,
/// calculated), and where the user is: the chosen place, or in automatic
/// mode their own position, for the Qibla. It never leaves the phone.
typedef ResolvedTimes = ({Timetable timetable, Place? place, GeoPoint at});

/// Times for [chosen], or, when it is null (automatic), for the official
/// place within 25 km of the phone, else calculated for its exact position.
/// With [Calculation.officialFirst] off, always calculated. Then the user's
/// minute changes are applied, labelled as adjusted.
///
/// [locate] and [timeZoneName] reach the phone; tests pass fakes. Throws
/// [LocationUnavailable] if automatic can't get a position,
/// [CalculationUnavailable] where calculation breaks down (near the poles),
/// and [TimesOutOfOrder] if the minute changes put the times out of order.
Future<ResolvedTimes> loadPlaceTimes({
  required Place? chosen,
  required DateTime now,
  required List<Place> places,
  required TimetableRepository repository,
  required Future<GeoPoint?> Function() locate,
  required Future<String> Function() timeZoneName,
  Calculation calculation = defaultCalculation,
}) async {
  final (:timetable, :place, :at) = await _unadjusted(
    chosen: chosen,
    now: now,
    places: places,
    repository: repository,
    locate: locate,
    timeZoneName: timeZoneName,
    calculation: calculation,
  );
  return (
    timetable: adjustTimetable(timetable, calculation.minutes),
    place: place,
    at: at,
  );
}

Future<ResolvedTimes> _unadjusted({
  required Place? chosen,
  required DateTime now,
  required List<Place> places,
  required TimetableRepository repository,
  required Future<GeoPoint?> Function() locate,
  required Future<String> Function() timeZoneName,
  required Calculation calculation,
}) async {
  if (chosen != null) {
    return (
      timetable: calculation.officialFirst
          ? await _official(chosen, now, repository, calculation)
          : _calculate(chosen.point, chosen.timeZone, now, calculation),
      place: chosen,
      at: chosen.point,
    );
  }
  final position = await locate();
  if (position == null) throw const LocationUnavailable();
  final nearest = calculation.officialFirst
      ? nearestOfficialPlace(position, places)
      : null;
  if (nearest != null) {
    return (
      timetable: await _official(nearest, now, repository, calculation),
      place: nearest,
      at: position,
    );
  }
  final zone = await timeZoneName();
  // Local clock times need the zone's rules; without them, don't guess.
  if (!tz.timeZoneDatabase.locations.containsKey(zone)) {
    throw CalculationUnavailable('Unknown time zone "$zone"');
  }
  return (
    timetable: _calculate(position, zone, now, calculation),
    place: null,
    at: position,
  );
}

/// [place]'s official timetable, or, if it can't be had (offline with
/// nothing saved, or not published yet), labelled calculated times for it.
Future<Timetable> _official(
  Place place,
  DateTime now,
  TimetableRepository repository,
  Calculation calculation,
) async {
  final [thisYear, nextYear] = await Future.wait([
    for (final year in _yearsFrom(place.timeZone, now))
      year == null
          ? Future<Timetable?>.value()
          : repository.load(place: place.timetablePath, year: year),
  ]);
  if (thisYear == null) {
    return _calculate(place.point, place.timeZone, now, calculation);
  }
  return nextYear == null ? thisYear : thisYear.followedBy(nextYear);
}

/// The times for [at] from now on, worked out the way the user chose.
Timetable _calculate(
  GeoPoint at,
  String zone,
  DateTime now,
  Calculation calculation,
) {
  Timetable timesOf(int year) => calculateTimetable(
    latitude: at.latitude,
    longitude: at.longitude,
    timeZone: zone,
    year: year,
    method: calculation.method ?? _methodFor(at, zone),
    custom: calculation.custom,
    highLatitude: calculation.highLatitude,
  );
  final [thisYear!, nextYear] = _yearsFrom(zone, now);
  final times = timesOf(thisYear);
  if (nextYear == null) return times;
  try {
    return times.followedBy(timesOf(nextYear));
  } on CalculationUnavailable {
    return times; // Next year's trouble must not hide today's times.
  }
}

/// How far ahead the times must reach: the widgets keep 30 days, and the
/// last night of those ends on the day after.
const _lookAhead = Duration(days: 31);

/// The year it is in [zone] and, in its last month, the next one too (else
/// null), so nothing stops at the last Isha of the year.
List<int?> _yearsFrom(String zone, DateTime now) {
  final year = _yearIn(zone, now);
  final ahead = _yearIn(zone, now.add(_lookAhead));
  return [year, ahead == year ? null : ahead];
}

/// The year it is in [zone]: New Year comes earlier in Riyadh than London.
int _yearIn(String zone, DateTime now) =>
    tz.TZDateTime.from(now, tz.getLocation(zone)).year;

/// "Automatic": the country's own method, known by its time zone, else the
/// Muslim World League's. Tatarstan shares Moscow's zone but has a muftiate
/// of its own, which does not add Moscow's minutes.
CalculatedMethod _methodFor(GeoPoint at, String zone) =>
    zone == 'Europe/Moscow' && distanceKm(at, _kazan) < _tatarstanRadiusKm
    ? CalculatedMethod.tatarstan
    : _ownMethods[zone] ?? CalculatedMethod.muslimWorldLeague;

const GeoPoint _kazan = (latitude: 55.7961, longitude: 49.1064);

/// Reaches Tatarstan's far towns (Bugulma), not Nizhny Novgorod.
const _tatarstanRadiusKm = 250;

/// The countries whose own method we compared with their official times. Add
/// one only after doing the same (see docs/sources.md).
const _ownMethods = {
  'Africa/Cairo': CalculatedMethod.egyptian,
  'Africa/Tunis': CalculatedMethod.tunisia,
  'Asia/Jakarta': CalculatedMethod.indonesian,
  'Asia/Jayapura': CalculatedMethod.indonesian,
  'Asia/Kuala_Lumpur': CalculatedMethod.jakim,
  'Asia/Kuching': CalculatedMethod.jakim,
  'Asia/Makassar': CalculatedMethod.indonesian,
  'Asia/Pontianak': CalculatedMethod.indonesian,
  'Asia/Riyadh': CalculatedMethod.ummAlQura,
  'Asia/Singapore': CalculatedMethod.singapore,
  'Europe/Istanbul': CalculatedMethod.turkiye,
  'Europe/Moscow': CalculatedMethod.russiaDumRf,
};
