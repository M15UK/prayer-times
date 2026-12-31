import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/widget_looks.dart';

void main() {
  test('Android knows every widget by the same name and size', () {
    const code =
        'android/app/src/main/kotlin/com/mesharialsadoun/prayer_times/widget';
    final drawn = File('$code/DrawnWidgets.kt').readAsStringSync();
    final styles = File('$code/WidgetStyles.kt').readAsStringSync();
    for (final widget in HomeWidget.values) {
      if (widget.hasLooks) {
        final size = '${widget.width.toInt()}f,\\s+${widget.height.toInt()}f';
        expect(
          drawn,
          matches(RegExp('"${widget.id}",\\s+\\w+::class.java,\\s+$size,')),
          reason: widget.name,
        );
      } else {
        expect(styles, contains('(${widget.id}::class.java'));
      }
    }
  });

  test('looks survive being saved', () {
    const looks = {
      HomeWidget.strip: lookGlass,
      HomeWidget.day: 'riyadh',
      HomeWidget.ring: '#2F62A0',
    };

    expect(readLooks(writeLooks(looks)), looks);
  });

  test('a widget or look this version does not know is left out', () {
    expect(readLooks('{"strip":"white","clockface":"white","day":"sparkle"}'), {
      HomeWidget.strip: lookWhite,
    });
  });

  test('saved text that is not looks is refused', () {
    expect(() => readLooks('["white"]'), throwsFormatException);
    expect(() => readLooks('not json'), throwsFormatException);
  });

  test('an own colour is written as Android reads it, and back', () {
    expect(lookOfColour(const Color(0xFF0A62A0)), '#0A62A0');
    expect(colourOfLook('#0A62A0'), const Color(0xFF0A62A0));
    expect(colourOfLook(lookGlass), isNull);
  });
}
