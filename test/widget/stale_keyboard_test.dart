import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/schedule_list.dart';
import 'package:prayer_times/screens/sky_painting.dart';

import 'home_screen_test.dart' show pumpHome;

// A phone can go on reporting a keyboard after it has closed. The page then
// made room for it: the painting and the times stopped two thirds of the way
// down, over black (a friend's phone, 31 December 2026).
void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('a keyboard that is no longer there never cuts the home page '
      'short', (tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 284);
    await pumpHome(
      tester,
      screen: const Size(360, 780),
      theme: appTheme(AppColour.valley, Brightness.dark),
    );

    expect(tester.getSize(find.byType(SkyPainting)), const Size(360, 780));
    expect(
      find
          .descendant(
            of: find.byType(ScheduleList),
            matching: find.text('Fajr'),
          )
          .hitTestable(),
      findsOneWidget,
    );
  });

  test('every page without typing ignores the keyboard', () {
    const typing = 'place_screen.dart'; // its list must stay above it
    final pages = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    for (final page in pages) {
      final code = page.readAsStringSync();
      final scaffolds = RegExp(r'\bScaffold\(').allMatches(code).length;
      final ignoring = 'resizeToAvoidBottomInset: false'
          .allMatches(code)
          .length;
      expect(
        ignoring,
        page.path.endsWith(typing) ? 0 : scaffolds,
        reason: page.path,
      );
    }
  });
}
