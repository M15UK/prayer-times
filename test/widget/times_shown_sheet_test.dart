import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/times_shown_sheet.dart';

/// Opens the sheet over a plain page, as the Times tab's sliders button does.
Future<DisplaySettings> pumpSheet(WidgetTester tester) async {
  final display = DisplaySettings();
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showTimesShownSheet(context, display),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return display;
}

void main() {
  testWidgets('shows a worked-out time and hides it again', (tester) async {
    final display = await pumpSheet(tester);
    final imsak = find.widgetWithText(CheckboxListTile, 'Imsak (precaution)');

    await tester.tap(imsak);
    await tester.pump();
    expect(display.hiddenExtras.value, isNot(contains(ExtraTime.imsak)));

    await tester.tap(imsak);
    await tester.pump();
    expect(display.hiddenExtras.value, contains(ExtraTime.imsak));
  });

  testWidgets('hides a prayer and shows it again', (tester) async {
    final display = await pumpSheet(tester);
    final sunrise = find.widgetWithText(CheckboxListTile, 'Sunrise');

    await tester.tap(sunrise);
    await tester.pump();
    expect(display.hiddenTimes.value, {Prayer.sunrise});
    expect(tester.widget<CheckboxListTile>(sunrise).value, isFalse);

    await tester.tap(sunrise);
    await tester.pump();
    expect(display.hiddenTimes.value, isEmpty);
  });
}
