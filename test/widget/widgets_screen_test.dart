import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/widget_editor.dart';
import 'package:prayer_times/screens/widgets_screen.dart';

/// A picture of one clear dot, standing in for Android's drawing.
final _dot = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  late ValueNotifier<WidgetLooks> looks;
  // What the phone was asked to draw and to add, oldest first.
  late List<(HomeWidget, WidgetLook)> drawn;
  late List<(HomeWidget, WidgetLook)> added;
  late bool canAdd;

  setUp(() {
    looks = ValueNotifier(const {});
    drawn = [];
    added = [];
    canAdd = true;
  });

  Future<void> pump(
    WidgetTester tester,
    Widget Function(WidgetTools tools) page, {
    Locale locale = const Locale('en'),
    Size screen = const Size(360, 780),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final WidgetTools tools = (
      preview: (widget, look) async {
        drawn.add((widget, look));
        return Uint8List.fromList(_dot);
      },
      add: (widget, look) async {
        added.add((widget, look));
        return canAdd;
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page(tools),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpGallery(WidgetTester tester, {Size? screen}) => pump(
    tester,
    (tools) => WidgetsScreen(looks: looks, tools: tools),
    screen: screen ?? const Size(360, 4000), // all of it, without scrolling
  );

  Future<void> pumpEditor(
    WidgetTester tester,
    HomeWidget widget, {
    Locale locale = const Locale('en'),
    Size screen = const Size(360, 780),
    double textScale = 1,
  }) => pump(
    tester,
    (tools) => WidgetEditor(widget: widget, looks: looks, tools: tools),
    locale: locale,
    screen: screen,
    textScale: textScale,
  );

  Future<void> choose(WidgetTester tester, String look) async {
    await tester.ensureVisible(find.text(look));
    await tester.pumpAndSettle();
    await tester.tap(find.text(look));
    await tester.pumpAndSettle();
  }

  testWidgets('the gallery shows every widget on its chosen look', (
    tester,
  ) async {
    looks.value = {HomeWidget.ring: lookWhite};

    await pumpGallery(tester);

    expect(drawn.toSet(), {
      for (final widget in HomeWidget.values)
        (widget, widget == HomeWidget.ring ? lookWhite : lookPrayers),
    });
  });

  testWidgets('every widget in the gallery has a name for screen readers, '
      'and opens its editor', (tester) async {
    await pumpGallery(tester);

    expect(find.bySemanticsLabel('Sun and prayers'), findsOneWidget);
    expect(find.bySemanticsLabel('Digital clock'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Sun and prayers'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<WidgetEditor>(find.byType(WidgetEditor)).widget,
      HomeWidget.sun,
    );
    expect(find.text('Sun and prayers'), findsOneWidget);
  });

  testWidgets('a look saves the moment it is chosen, and is drawn', (
    tester,
  ) async {
    looks.value = {HomeWidget.day: lookGlass};
    await pumpEditor(tester, HomeWidget.ring);

    await choose(tester, 'White');

    expect(looks.value, {
      HomeWidget.day: lookGlass,
      HomeWidget.ring: lookWhite,
    });
    expect(drawn.last, (HomeWidget.ring, lookWhite));
  });

  testWidgets('offers the four paintings by name', (tester) async {
    await pumpEditor(tester, HomeWidget.next);

    await choose(tester, 'Riyadh');

    expect(looks.value, {HomeWidget.next: 'riyadh'});
  });

  testWidgets('my colour opens two sliders; the colour saves when let go', (
    tester,
  ) async {
    await pumpEditor(tester, HomeWidget.next);
    expect(find.byType(Slider), findsNothing);

    await choose(tester, 'Pick a colour');
    final before = looks.value[HomeWidget.next]!;
    expect(colourOfLook(before), isNotNull);

    await tester.ensureVisible(find.byType(Slider).first);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider).first, const Offset(-90, 0));
    await tester.pumpAndSettle();

    final after = looks.value[HomeWidget.next]!;
    expect(colourOfLook(after), isNotNull);
    expect(after, isNot(before));
    expect(drawn.last, (HomeWidget.next, after));
  });

  testWidgets('a saved colour is still mine when the page opens again', (
    tester,
  ) async {
    looks.value = {HomeWidget.next: '#2F62A0'};

    await pumpEditor(tester, HomeWidget.next);

    expect(find.byType(Slider), findsNWidgets(2));
    expect(looks.value, {HomeWidget.next: '#2F62A0'});
  });

  testWidgets('adds the widget with its look', (tester) async {
    looks.value = {HomeWidget.list: lookClear};
    await pumpEditor(tester, HomeWidget.list);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(added, [(HomeWidget.list, lookClear)]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('says how to add it by hand when the phone cannot', (
    tester,
  ) async {
    canAdd = false;
    await pumpEditor(tester, HomeWidget.next);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.textContaining('own Widgets list'), findsOneWidget);
  });

  testWidgets('the first six have no looks, only adding', (tester) async {
    await pumpEditor(tester, HomeWidget.mini);

    expect(find.text('White'), findsNothing);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(added.single.$1, HomeWidget.mini);
  });

  testWidgets('fits a small phone in Arabic at twice the text size', (
    tester,
  ) async {
    for (final widget in [
      HomeWidget.hijriMonth,
      HomeWidget.list,
      HomeWidget.strip,
    ]) {
      await pumpEditor(
        tester,
        widget,
        locale: const Locale('ar'),
        screen: const Size(320, 568),
        textScale: 2,
      );
      await choose(tester, 'اختر لونا');
      expect(tester.takeException(), isNull);
    }
  });
}
