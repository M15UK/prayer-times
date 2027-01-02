import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/calculation_settings.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/l10n/app_language.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/settings_screen.dart';
import 'package:prayer_times/screens/widgets_screen.dart';

void main() {
  /// The Settings tab, counting taps on its place and share rows.
  Future<({List<String> taps})> pumpSettings(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    WidgetTools? widgetTools,
  }) async {
    final taps = <String>[];
    // A tall screen, so each page opened is built without scrolling.
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SettingsScreen(
            language: ValueNotifier(AppLanguage.phone),
            asrMethod: ValueNotifier(AsrMethod.standard),
            display: DisplaySettings(),
            calculation: CalculationSettings(),
            onChangePlace: () => taps.add('place'),
            onShare: () => taps.add('share'),
            widgetTools: widgetTools,
          ),
        ),
      ),
    );
    return (taps: taps);
  }

  Future<void> open(WidgetTester tester, String row) async {
    await tester.tap(find.text(row));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('lists calculation, location, display, share and privacy, '
      'each with a round icon', (tester) async {
    await pumpSettings(tester);

    for (final row in [
      'Prayer calculation',
      'Location',
      'Display',
      'Share the app',
      'Privacy and sources',
    ]) {
      expect(find.text(row), findsOneWidget);
    }
    expect(find.byType(CircleAvatar), findsNWidgets(5));
  });

  testWidgets('opens the Prayer calculation page, with the Asr choice', (
    tester,
  ) async {
    await pumpSettings(tester);

    await open(tester, 'Prayer calculation');

    expect(find.text('Asr time'), findsOneWidget);
  });

  testWidgets('opens the Display page, which has the language too', (
    tester,
  ) async {
    await pumpSettings(tester);

    await open(tester, 'Display');

    expect(find.text('Time format'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
  });

  testWidgets('opens the Widgets page where the phone has widgets', (
    tester,
  ) async {
    await pumpSettings(tester);
    expect(find.text('Widgets'), findsNothing);

    await pumpSettings(
      tester,
      widgetTools: (
        preview: (_, _) async => null,
        add: (_, _) async => true,
        placed: () async => const [],
        save: (_, _) async {},
      ),
    );
    await open(tester, 'Widgets');

    expect(find.byType(WidgetsScreen), findsOneWidget);
  });

  testWidgets('opens the place list and the share sheet', (tester) async {
    final (:taps) = await pumpSettings(tester);

    await tester.tap(find.text('Location'));
    await tester.tap(find.text('Share the app'));

    expect(taps, ['place', 'share']);
  });

  testWidgets('opens a full privacy policy: nothing collected, location '
      'kept on the phone, a contact, and the sources', (tester) async {
    await pumpSettings(tester);

    await open(tester, 'Privacy and sources');

    for (final heading in [
      'Information we collect',
      'Your location',
      'Internet use',
      'Permissions',
      'Children',
      'Contact',
      'Where the times come from',
    ]) {
      expect(find.text(heading), findsOneWidget, reason: heading);
    }
    expect(find.textContaining('never leaves your phone'), findsOneWidget);
    expect(
      find.textContaining('github.com/M15UK/prayer-times/issues'),
      findsOneWidget,
    );
    expect(find.textContaining('Last updated'), findsOneWidget);
  });

  testWidgets('speaks Arabic', (tester) async {
    await pumpSettings(tester, locale: const Locale('ar'));

    expect(find.text('مشاركة التطبيق'), findsOneWidget);
    expect(find.text('الخصوصية والمصادر'), findsOneWidget);
  });
}
