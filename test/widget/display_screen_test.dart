import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/l10n/app_language.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/display_screen.dart';

void main() {
  /// The Display page in English, with fresh (unsaved) choices.
  Future<DisplaySettings> pumpDisplay(WidgetTester tester) async {
    // A tall screen, so the whole list is built without scrolling.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final display = DisplaySettings();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DisplayScreen(
          display: display,
          language: ValueNotifier(AppLanguage.phone),
        ),
      ),
    );
    return display;
  }

  testWidgets('chooses light or dark', (tester) async {
    final display = await pumpDisplay(tester);

    await tester.tap(find.text('Dark'));
    await tester.pump();

    expect(display.themeMode.value, ThemeMode.dark);
  });

  testWidgets('chooses a style: Sky, Warm or wallpaper colours, with no '
      'extra explanation', (tester) async {
    final display = await pumpDisplay(tester);

    expect(find.text('Style'), findsOneWidget);
    expect(find.text('Sky'), findsOneWidget);
    expect(find.text('Wallpaper colours'), findsOneWidget);
    expect(find.text('Teal'), findsNothing); // the old colours are gone
    expect(find.textContaining('Android 12'), findsNothing);
    await tester.tap(find.text('Warm'));
    await tester.pump();

    expect(display.colour.value, AppColour.warm);
  });

  testWidgets('chooses 12- or 24-hour time', (tester) async {
    final display = await pumpDisplay(tester);

    await tester.tap(find.text('12-hour (5:53 PM)'));
    await tester.pump();

    expect(display.clock.value, ClockFormat.twelveHour);
  });
}
