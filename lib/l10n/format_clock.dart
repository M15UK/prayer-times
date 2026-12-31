import 'package:intl/intl.dart';
import 'package:prayer_times/l10n/app_localizations.dart';

final _hoursMinutes = RegExp(r'^(\d{2}):(\d{2})$');

/// A timetable time ("17:53") as chosen: unchanged in 24-hour time,
/// otherwise "5:53 PM" (ص/م in Arabic), in Arabic numerals in Arabic.
/// Anything that isn't a valid time is shown as it is.
String formatClock(
  String time, {
  required bool is24Hour,
  required AppLocalizations text,
}) {
  final parts = _hoursMinutes.firstMatch(time);
  final hour = int.tryParse(parts?.group(1) ?? '');
  if (is24Hour || parts == null || hour == null || hour > 23) {
    return localDigits(time, text.localeName);
  }
  final twelveHour = hour % 12 == 0 ? 12 : hour % 12;
  return localDigits(
    '$twelveHour:${parts.group(2)} ${hour < 12 ? text.am : text.pm}',
    text.localeName,
  );
}

/// A time from [formatClock] without its AM or PM, for where the column or
/// the icon already says which it is.
String clockDigits(String time) => time.split(' ').first;

/// "Sun 25 Oct" (in Arabic "الأحد ٢٥ أكتوبر"), in the same numerals as the
/// times, so a line never mixes two kinds.
String shortDate(DateTime date, String locale) =>
    localDate('EEE d MMM', date, locale);

/// [date] written as [pattern] says, in [locale]'s words and numerals.
String localDate(String pattern, DateTime date, String locale) =>
    localDigits(DateFormat(pattern, locale).format(date), locale);

/// Sunday to Saturday, short, in [locale]'s words: "Sun", and in Arabic
/// "أحد" without its "ال", to fit a narrow column.
List<String> weekdayNames(String locale) => [
  for (var day = 1; day <= DateTime.daysPerWeek; day++)
    // November 2026 begins on a Sunday.
    localDate(
      'EEE',
      DateTime(2026, 11, day),
      locale,
    ).replaceFirst(RegExp('^ال'), ''),
];

/// [text] in [locale]'s numerals: Arabic numerals (٠ to ٩) in Arabic,
/// 0 to 9 otherwise.
String localDigits(String text, String locale) => locale.startsWith('ar')
    ? text.replaceAllMapped(
        RegExp('[0-9]'),
        (digit) => String.fromCharCode(0x0660 + int.parse(digit[0]!)),
      )
    : westernDigits(text);

/// Swaps Arabic numerals (٠ to ٩) for 0 to 9: the home-screen widgets draw
/// their times in Western digits, so their dates match.
String westernDigits(String text) => text.replaceAllMapped(
  RegExp('[٠-٩]'),
  (digit) => '${digit[0]!.codeUnitAt(0) - 0x0660}',
);
