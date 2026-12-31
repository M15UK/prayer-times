import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/compass.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/qibla_notice.dart';
import 'package:prayer_times/screens/qibla_ring.dart';
import 'package:prayer_times/screens/qibla_tab.dart';
import 'package:prayer_times/screens/sky_painting.dart';

import 'home_screen_test.dart' show pumpHome;

/// The least clear sky above and below the notice. The dot of القبلة hangs a
/// little below its own line, so it needs more than none.
const _clear = 10.0;

void main() {
  setUpAll(() async {
    tzdata.initializeTimeZones();
    final font = File('assets/fonts/readex_pro/ReadexPro-Variable.ttf')
        .readAsBytesSync();
    await (FontLoader(
      appFont,
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
  });

  for (final (language, tab, qibla) in [
    ('en', 'Qibla', 'Qibla'),
    ('ar', 'القبلة', 'القبلة'),
  ]) {
    testWidgets('on your phone, in the real font, the warning touches neither '
        'the words above it nor the ring, and is centred ($language)', (
      tester,
    ) async {
      final compass = StreamController<CompassReading>.broadcast(sync: true);
      addTearDown(compass.close);
      await pumpHome(
        tester,
        locale: Locale(language),
        theme: appTheme(AppColour.alGhatRoad, Brightness.light),
        // The front screen of a Galaxy Fold, in logical pixels.
        screen: const Size(411, 960),
        statusBar: 39,
        compass: (_) => compass.stream,
      );
      await tester.tap(find.byTooltip(tab));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      Future<void> face({required bool isDisturbed}) async {
        compass.add((heading: 119, isWeak: false, isDisturbed: isDisturbed));
        await tester.pump();
      }

      await face(isDisturbed: false);
      final before = tester.getRect(find.byType(QiblaRing));
      await face(isDisturbed: true);
      final word = tester.getRect(
        find.descendant(of: find.byType(QiblaTab), matching: find.text(qibla)),
      );
      final notice = tester.getRect(find.byType(QiblaNotice));
      final ring = tester.getRect(find.byType(QiblaRing));

      expect(notice.top - word.bottom, greaterThanOrEqualTo(_clear));
      expect(ring.top - notice.bottom, greaterThanOrEqualTo(_clear));
      expect(ring, before); // nothing jumps as it comes
      // Riyadh's tower and Al Ghat's ridge start clear of the ring too.
      final picture = tester.getRect(find.byKey(paintingKey));
      expect(
        picture.top + alGhatRoadPainting.subjectTop * picture.height,
        greaterThan(ring.bottom + _clear),
      );
      for (final line in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(QiblaNotice),
          matching: find.byType(Text),
        ),
      )) {
        expect(
          tester.getCenter(find.byWidget(line)).dx,
          closeTo(411 / 2, 1),
          reason: line.data,
        );
      }
    });
  }
}
