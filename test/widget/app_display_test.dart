import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/home_screen.dart';

import 'app_language_test.dart' show pumpApp;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  /// The look of the home screen once the app has started.
  ThemeData homeTheme(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(HomeScreen)));

  testWidgets('uses dark when chosen, whatever the phone', (tester) async {
    final display = DisplaySettings()..themeMode.value = ThemeMode.dark;

    await pumpApp(tester, phoneLanguage: 'en', display: display);

    expect(homeTheme(tester).brightness, Brightness.dark);
  });

  testWidgets('starts in Valley', (tester) async {
    await pumpApp(tester, phoneLanguage: 'en');

    expect(homeTheme(tester).extension<SkyColours>()?.painting, valleyPainting);
  });

  testWidgets('dresses the whole app in the chosen style', (tester) async {
    final display = DisplaySettings()..colour.value = AppColour.riyadh;

    await pumpApp(tester, phoneLanguage: 'en', display: display);

    expect(homeTheme(tester).extension<SkyColours>()?.painting, riyadhPainting);
  });
}
