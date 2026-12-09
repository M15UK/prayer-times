import 'package:prayer_times/data/adjusted_timetable.dart';
import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/bidi_text.dart';
import 'package:prayer_times/l10n/prayer_name.dart';

/// "Source: …" for [timetable], as the app shows it. Calculated times name
/// their method ("Method: …") rather than a source, so they never pass for
/// an official timetable; times the user moved say "Adjusted" and by how
/// much.
String sourceLine(Timetable timetable, AppLocalizations text) {
  final method = _methodOf(timetable, text);
  if (isAdjusted(timetable)) {
    final changes = minuteChanges(timetable.adjustments, text);
    return text.adjustedFrom(
      changes,
      method == null ? _sourceName(timetable, text) : text.methodNamed(method),
    );
  }
  return method == null
      ? text.source(_sourceName(timetable, text))
      : text.methodSource(method);
}

/// The calculation method's name, or null for a published timetable.
String? _methodOf(Timetable timetable, AppLocalizations text) =>
    switch (calculatedMethodOf(timetable)) {
      final method? => text.methodName(method.name),
      // A method this version doesn't know: its id, still as a method.
      null when isCalculated(timetable) => timetable.sourceId.substring(
        timetable.sourceId.indexOf('-') + 1,
      ),
      null => null,
    };

String _sourceName(Timetable timetable, AppLocalizations text) =>
    // The official Saudi credit, translated as agreed with KACST.
    timetable.sourceId == 'umm-al-qura'
    ? text.sourceUmmAlQura
    : isolated(timetable.sourceName);

/// "Fajr +2 min, Isha −3 min", in the order of the day.
String minuteChanges(Map<Prayer, int> changes, AppLocalizations text) => [
  for (final prayer in Prayer.values)
    if (changes[prayer] case final change? when change != 0)
      text.minuteChange(prayerName(text, prayer), signedMinutes(change)),
].join(text.listSeparator);
