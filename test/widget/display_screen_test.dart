import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/l10n/app_language.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/display_screen.dart';
import 'package:prayer_times/screens/style_picker.dart';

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

  testWidgets('chooses a style from a preview of each: Valley, Riyadh, Al '
      'Ghat, Al Ghat road, Plain sky, Warm or wallpaper colours', (
    tester,
  ) async {
    final display = await pumpDisplay(tester);

    expect(find.text('Style'), findsOneWidget);
    for (final name in [
      'Valley',
      'Riyadh',
      'Al Ghat',
      'Al Ghat road',
      'Plain sky',
      'Warm',
      'Wallpaper colours',
    ]) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.byType(StylePreview), findsNWidgets(7));
    // The four paintings' previews show them; the others have none.
    expect(
      find.descendant(
        of: find.byType(StylePreview),
        matching: find.byType(Image),
      ),
      findsNWidgets(4),
    );
    expect(find.text('Teal'), findsNothing); // the old colours are gone
    expect(find.textContaining('Android 12'), findsNothing);
    await tester.tap(find.text('Plain sky'));
    await tester.pump();

    expect(display.colour.value, AppColour.sky);
    // The chosen one is ticked, not only ringed in colour.
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await tester.tap(find.text('Warm'));
    await tester.pump();

    expect(display.colour.value, AppColour.warm);
  });

  testWidgets('screen readers hear the styles as one choice, with the '
      'chosen one selected', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpDisplay(tester); // Valley, until another is chosen

    expect(
      tester.getSemantics(find.text('Valley')),
      isSemantics(
        label: 'Valley',
        isInMutuallyExclusiveGroup: true,
        isChecked: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Plain sky')),
      isSemantics(label: 'Plain sky', isChecked: false),
    );
    semantics.dispose();
  });

  testWidgets('chooses 12- or 24-hour time', (tester) async {
    final display = await pumpDisplay(tester);

    await tester.tap(find.text('12-hour (5:53 PM)'));
    await tester.pump();

    expect(display.clock.value, ClockFormat.twelveHour);
  });
}
