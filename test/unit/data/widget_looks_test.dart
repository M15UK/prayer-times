import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/widget_looks.dart';

void main() {
  test('Android knows every widget by the same name, size, look and parts', () {
    final entries = File(
      'android/app/src/main/kotlin/com/mesharialsadoun/prayer_times/widget/DrawnWidgets.kt',
    ).readAsStringSync().split(RegExp(r'\n {4}(?=[A-Z][A-Z_]+\()'));
    for (final widget in HomeWidget.values) {
      final entry = entries.singleWhere(
        (entry) => entry.contains('"${widget.id}"'),
      );
      final size = '${widget.width.toInt()}f,\\s+${widget.height.toInt()}f';
      expect(entry, matches(RegExp('\\w+::class.java,\\s+$size')));

      Set<String>? parts(String name) =>
          RegExp('\\b$name = setOf\\((.*?)\\)')
              .firstMatch(entry)
              ?.group(1)
              ?.split(', ')
              .map(_partName)
              .toSet();
      final offered = parts('offered') ?? const {};
      expect(widget.offered.map((part) => part.name).toSet(), offered);
      expect(
        widget.shown.map((part) => part.name).toSet(),
        parts('shown') ?? offered,
        reason: widget.name,
      );
      expect(
        entry.contains('look = Look.Glass(START_LEVEL)'),
        widget.look == lookOfLevel(startLevel),
        reason: widget.name,
      );
    }
  });

  test('what each widget stands on and shows survives being saved', () {
    final setups = {
      HomeWidget.strip: HomeWidget.strip.setup.withLook(lookGlass),
      HomeWidget.day: const WidgetSetup('riyadh', {
        WidgetPart.timer,
        WidgetPart.line,
      }),
      HomeWidget.ring: const WidgetSetup('#2F62A0', {}, size: 85),
      HomeWidget.mini: HomeWidget.mini.setup.withSize(90),
      HomeWidget.glass: HomeWidget.glass.setup.withLook(lookOfLevel(80)),
    };

    expect(readSetups(writeSetups(setups)), setups);
  });

  test('a look saved before parts could be chosen keeps the widget whole', () {
    expect(readSetups('{"day":"white"}'), {
      HomeWidget.day: WidgetSetup(lookWhite, HomeWidget.day.shown),
    });
  });

  test('a widget, look or part this version does not know is left out', () {
    expect(
      readSetups(
        '{"strip":"white","clockface":"white","day":"sparkle","ring":7,'
        '"list":{"look":"liquid101","parts":["date","sparkle","line"]}}',
      ),
      {
        HomeWidget.strip: HomeWidget.strip.setup.withLook(lookWhite),
        HomeWidget.day: HomeWidget.day.setup,
        HomeWidget.ring: HomeWidget.ring.setup,
        HomeWidget.list: const WidgetSetup(lookPrayers, {WidgetPart.date}),
      },
    );
  });

  test('saved text that is not a list of widgets is refused', () {
    expect(() => readSetups('["white"]'), throwsFormatException);
    expect(() => readSetups('not json'), throwsFormatException);
  });

  test('a text size that is missing or impossible never breaks a widget', () {
    int size(String saved) => readSetup(saved, HomeWidget.day).size;

    expect(size('{"look":"white"}'), ownSize);
    expect(size('{"size":"huge"}'), ownSize);
    expect(size('{"size":1}'), smallestSize);
    expect(size('{"size":900}'), largestSize);
  });

  test('Android lets the words be as small and as large as the app does', () {
    final setup = File(
      'android/app/src/main/kotlin/com/mesharialsadoun/prayer_times/widget/WidgetSetup.kt',
    ).readAsStringSync();

    expect(setup, contains('val SIZES = $smallestSize..$largestSize'));
    expect(setup, contains('const val OWN_SIZE = $ownSize'));
  });

  test('a part is switched on or off', () {
    final setup = HomeWidget.slim.setup.withPart(WidgetPart.date, shown: false);

    expect(setup.parts, {WidgetPart.timer});
    expect(setup.withPart(WidgetPart.date, shown: true), HomeWidget.slim.setup);
  });

  test('an own colour is written as Android reads it, and back', () {
    expect(lookOfColour(const Color(0xFF0A62A0)), '#0A62A0');
    expect(colourOfLook('#0A62A0'), const Color(0xFF0A62A0));
    expect(colourOfLook(lookGlass), isNull);
  });

  test('a glass level is written as Android reads it, and back', () {
    expect(lookOfLevel(0), 'liquid0');
    expect(levelOfLook('liquid100'), 100);
    expect(levelOfLook(lookGlass), isNull);
    expect(levelOfLook('liquid101'), isNull);
  });
}

/// "Part.TIMER" as Dart names it.
String _partName(String part) =>
    part.trim().replaceAll('Part.', '').toLowerCase();
