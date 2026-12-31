import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/app_update.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/update_reminder.dart';

/// A stand-in for the daily check: due until told.
class FakeCheck implements UpdateCheck {
  FakeCheck({this.due = true});

  bool due;
  int timesTold = 0;

  @override
  Future<bool> isDue() async => due;

  @override
  void told() {
    due = false;
    timesTold++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<List<String>> pump(
    WidgetTester tester,
    FakeCheck check, {
    Locale locale = const Locale('en'),
    double textScale = 1,
    Size screen = const Size(411, 960),
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: UpdateReminder(
          check: check,
          openDownload: () async => opened.add('download'),
          child: const Scaffold(body: Text('the times')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return opened;
  }

  Future<void> comeBack(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('a newer version: Update opens the download', (tester) async {
    final check = FakeCheck();
    final opened = await pump(tester, check);
    expect(find.text('Update available'), findsOneWidget);
    expect(check.timesTold, 1);

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(opened, ['download']);
    expect(find.text('Update available'), findsNothing);
  });

  testWidgets('Later closes it and opens nothing', (tester) async {
    final opened = await pump(tester, FakeCheck());

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();

    expect(find.text('Update available'), findsNothing);
    expect(find.text('the times'), findsOneWidget);
    expect(opened, isEmpty);
  });

  testWidgets('nothing newer: nothing shows', (tester) async {
    await pump(tester, FakeCheck(due: false));

    expect(find.text('Update available'), findsNothing);
  });

  testWidgets('asks again when the app comes back to the front', (
    tester,
  ) async {
    final check = FakeCheck(due: false);
    await pump(tester, check);

    check.due = true; // the next day
    await comeBack(tester);

    expect(find.text('Update available'), findsOneWidget);
  });

  testWidgets('never over another page, like a prayer alert: it waits for '
      'the times to be in front', (tester) async {
    final check = FakeCheck(due: false);
    await pump(tester, check);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator))
      ..push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('a prayer alert')),
        ),
      ).ignore();
    await tester.pumpAndSettle();

    check.due = true;
    await comeBack(tester);
    expect(find.text('Update available'), findsNothing);
    expect(check.timesTold, 0); // not used up for today

    navigator.pop();
    await tester.pumpAndSettle();
    await comeBack(tester);
    expect(find.text('Update available'), findsOneWidget);
  });

  testWidgets('one at a time, however often the app comes back', (
    tester,
  ) async {
    final check = FakeCheck();
    await pump(tester, check);
    check.due = true;
    await comeBack(tester);

    expect(find.text('Update available'), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('fits a small phone with very large text ($locale)', (
      tester,
    ) async {
      await pump(
        tester,
        FakeCheck(),
        locale: locale,
        textScale: 2,
        screen: const Size(320, 568),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(FilledButton), findsNWidgets(2));
    });
  }
}
