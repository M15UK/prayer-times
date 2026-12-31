import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/data/qibla.dart';

void main() {
  group('the direction of the Kaaba, clockwise from true north', () {
    // Known directions, from the tests of the Adhan library.
    for (final (name, latitude, longitude, degrees) in const [
      ('London', 51.5072, -0.1276, 118.99),
      ('New York', 40.7128, -74.0059, 58.48),
      ('Anchorage', 61.2181, -149.9003, 350.88),
      ('Sydney', -33.8688, 151.2093, 277.50),
      ('Islamabad', 33.7294, 73.0931, 255.88),
      ('Tokyo', 35.6895, 139.6917, 293.02),
    ]) {
      test('from $name', () {
        expect(
          qiblaFrom((latitude: latitude, longitude: longitude)),
          closeTo(degrees, 0.02),
        );
      });
    }
  });

  test('the Kaaba is about 4,794 km from London', () {
    expect(distanceKm(london.point, kaaba), closeTo(4794, 2));
  });

  group('how far to turn', () {
    test('is to the right when the Qibla is clockwise', () {
      expect(turnTo(119, from: 85), 34);
    });

    test('is to the left when it is the other way', () {
      expect(turnTo(119, from: 150), -31);
    });

    test('takes the short way round past north', () {
      expect(turnTo(10, from: 350), 20);
      expect(turnTo(350, from: 10), -20);
    });

    test('is nothing when already facing it', () {
      expect(turnTo(119, from: 119), 0);
    });
  });

  group('facing the Qibla', () {
    test('starts within 3 degrees, either side', () {
      expect(isFacing(3, already: false), isTrue);
      expect(isFacing(-3, already: false), isTrue);
      expect(isFacing(3.1, already: false), isFalse);
    });

    test('lasts to 5 degrees, so a shaky hand does not buzz again and '
        'again', () {
      expect(isFacing(-5, already: true), isTrue);
      expect(isFacing(5.1, already: true), isFalse);
    });
  });
}
