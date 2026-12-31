import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/hijri_month.dart';

void main() {
  test('finds the month a date is in, and its day', () {
    // The official site: 25 October 2026 is 14 Jumada al-Ula 1448.
    final month = HijriMonth.of(DateTime(2026, 10, 25));

    expect((month.year, month.month), (1448, 5));
    expect(month.dayOf(DateTime(2026, 10, 25)), 14);
    expect(month.date(14), DateTime(2026, 10, 25));
  });

  test('knows how long each month is, across a new year', () {
    const rajab = HijriMonth(1448, 7);

    expect(rajab.length, 30);
    expect(rajab.date(1), DateTime(2026, 12, 10));
    expect(rajab.date(30), DateTime(2027, 1, 8));
    expect(const HijriMonth(1448, 9).length, 29); // Ramadan
  });

  test('a date outside the month has no day in it', () {
    const rajab = HijriMonth(1448, 7);

    expect(rajab.dayOf(DateTime(2026, 12, 9)), isNull);
    expect(rajab.dayOf(DateTime(2027, 1, 9)), isNull);
  });

  test('steps from month to month and year to year', () {
    expect(const HijriMonth(1448, 12).next, const HijriMonth(1449, 1));
    expect(const HijriMonth(1449, 1).previous, const HijriMonth(1448, 12));
  });

  test('stops where the dates have not been checked', () {
    expect(const HijriMonth(1446, 7).previous, isNull);
    expect(const HijriMonth(1451, 2).next, isNull);
    // Still a way back, should the app outlive the checked months.
    expect(const HijriMonth(1452, 1).next, isNull);
    expect(const HijriMonth(1452, 1).previous, const HijriMonth(1451, 12));
  });

  test('every month begins the day after the one before ends', () {
    var month = const HijriMonth(1446, 7);
    var checked = 0;
    for (var next = month.next; next != null; next = month.next) {
      final last = month.date(month.length);
      expect(next.date(1), DateTime(last.year, last.month, last.day + 1));
      month = next;
      checked++;
    }
    expect(checked, 55); // Rajab 1446 to Safar 1451
  });

  test('marks the start of Ramadan and both Eids, and nothing else', () {
    final marked = {
      for (var month = 1; month <= 12; month++)
        for (var day = 1; day <= HijriMonth(1448, month).length; day++)
          (month, day): ?HijriMonth(1448, month).occasionOn(day),
    };

    expect(marked, {
      (9, 1): Occasion.ramadan,
      (10, 1): Occasion.eidAlFitr,
      (12, 10): Occasion.eidAlAdha,
    });
    expect(const HijriMonth(1448, 9).date(1), DateTime(2027, 2, 8));
    expect(const HijriMonth(1448, 10).date(1), DateTime(2027, 3, 9));
    expect(const HijriMonth(1448, 12).date(10), DateTime(2027, 5, 16));
  });
}
