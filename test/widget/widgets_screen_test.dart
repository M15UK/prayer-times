import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/main.dart';
import 'package:prayer_times/screens/bar_slider.dart';
import 'package:prayer_times/screens/widget_editor.dart';
import 'package:prayer_times/screens/widgets_screen.dart';

/// A picture of one clear dot, standing in for Android's drawing.
final _dot = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  late ValueNotifier<WidgetSetups> looks;
  // What the phone was asked to draw and to add, oldest first.
  late List<(HomeWidget, WidgetSetup)> drawn;
  late List<(HomeWidget, WidgetSetup)> added;
  late bool canAdd;
  // The widgets on the home screen, and the changes made to them.
  late List<PlacedWidget> placed;
  late List<(int, WidgetSetup)> saved;

  setUp(() {
    looks = ValueNotifier(const {});
    drawn = [];
    added = [];
    canAdd = true;
    placed = [];
    saved = [];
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
      preview: (widget, setup) async {
        drawn.add((widget, setup));
        return Uint8List.fromList(_dot);
      },
      add: (widget, setup) async {
        added.add((widget, setup));
        return canAdd;
      },
      placed: () async => placed,
      save: (id, setup) async => saved.add((id, setup)),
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
    screen: screen ?? const Size(360, 5000), // all of it, without scrolling
  );

  Future<void> pumpEditor(
    WidgetTester tester,
    HomeWidget widget, {
    Locale locale = const Locale('en'),
    Size screen = const Size(360, 780),
    double textScale = 1,
  }) => pump(
    tester,
    (tools) => WidgetEditor(
      widget: widget,
      setup: looks.value[widget] ?? widget.setup,
      onChanged: (setup) => looks.value = {...looks.value, widget: setup},
      tools: tools,
      canAdd: true,
    ),
    locale: locale,
    screen: screen,
    textScale: textScale,
  );

  /// Scrolls the page down to [choice], which isn't built until then.
  Future<void> reach(WidgetTester tester, Finder choice) async {
    await tester.dragUntilVisible(
      choice,
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.ensureVisible(choice);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String look) async {
    await reach(tester, find.text(look));
    await tester.tap(find.text(look));
    await tester.pumpAndSettle();
  }

  Finder sliderOf(String label) => find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is BarSlider && widget.label == label,
    ),
    matching: find.byType(Slider),
  );

  Future<void> drag(WidgetTester tester, String label, double by) async {
    await reach(tester, sliderOf(label));
    await tester.drag(sliderOf(label), Offset(by, 0));
    await tester.pumpAndSettle();
  }

  testWidgets('the gallery shows every widget on its chosen look', (
    tester,
  ) async {
    final white = HomeWidget.ring.setup.withLook(lookWhite);
    looks.value = {HomeWidget.ring: white};

    await pumpGallery(tester);

    expect(drawn.toSet(), {
      for (final widget in HomeWidget.values)
        if (!widget.onLockScreen)
          (widget, widget == HomeWidget.ring ? white : widget.setup),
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
    final day = HomeWidget.day.setup.withLook(lookGlass);
    final ring = HomeWidget.ring.setup.withLook(lookWhite);
    looks.value = {HomeWidget.day: day};
    await pumpEditor(tester, HomeWidget.ring);

    await choose(tester, 'White');

    expect(looks.value, {HomeWidget.day: day, HomeWidget.ring: ring});
    expect(drawn.last, (HomeWidget.ring, ring));
  });

  testWidgets('a part switched off is saved, and the rest stays', (
    tester,
  ) async {
    await pumpEditor(tester, HomeWidget.day, screen: const Size(360, 1400));
    expect(find.byType(SwitchListTile), findsNWidgets(5));

    await choose(tester, 'Date');

    expect(looks.value, {
      HomeWidget.day: const WidgetSetup(lookPrayers, {
        WidgetPart.timer,
        WidgetPart.line,
        WidgetPart.times,
      }),
    });
    expect(drawn.last, (HomeWidget.day, looks.value[HomeWidget.day]));
  });

  testWidgets('glass has a level, saved when let go', (tester) async {
    await pumpEditor(tester, HomeWidget.glass);

    await drag(tester, 'Glass level', 500);

    expect(levelOfLook(looks.value[HomeWidget.glass]!.look), 100);
    expect(drawn.last.$2.look, 'liquid100');
  });

  for (final widget in [HomeWidget.day, HomeWidget.prayerStrip]) {
    testWidgets('the words of the ${widget.name} widget can be made smaller or '
        'larger', (tester) async {
      await pumpEditor(tester, widget);

      await drag(tester, 'Text size', -500);
      expect(looks.value[widget], widget.setup.withSize(smallestSize));
      expect(drawn.last, (widget, looks.value[widget]));

      await drag(tester, 'Text size', 800);
      expect(looks.value[widget]!.size, largestSize);
    });
  }

  testWidgets('the slider stays clear of the phone\'s own Back gesture', (
    tester,
  ) async {
    tester.view.systemGestureInsets = const FakeViewPadding(
      left: 30,
      right: 30,
    );
    await pumpEditor(tester, HomeWidget.day);

    await reach(tester, sliderOf('Text size'));

    final slider = tester.getRect(sliderOf('Text size'));
    expect(slider.left, greaterThan(30));
    expect(slider.right, lessThan(330));
  });

  testWidgets('a screen reader hears how large the words are', (tester) async {
    await pumpEditor(tester, HomeWidget.day);

    await reach(tester, sliderOf('Text size'));

    expect(find.semantics.byValue('100%'), findsOne);
  });

  testWidgets('a widget on the lock screen has its own heading and size', (
    tester,
  ) async {
    placed = [
      (id: 9, widget: HomeWidget.lockSmall, setup: HomeWidget.lockSmall.setup),
    ];
    await pumpGallery(tester);
    expect(find.text('On your lock screen'), findsOneWidget);
    expect(find.text('On your home screen'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Timer, small').first);
    await tester.pumpAndSettle();
    expect(find.text('Add'), findsNothing);
    expect(find.text('White'), findsNothing);
    await drag(tester, 'Text size', -500);

    expect(saved, [(9, HomeWidget.lockSmall.setup.withSize(smallestSize))]);
  });

  testWidgets('each widget on the home screen is changed on its own', (
    tester,
  ) async {
    placed = [
      (id: 7, widget: HomeWidget.ring, setup: HomeWidget.ring.setup),
      (
        id: 8,
        widget: HomeWidget.ring,
        setup: HomeWidget.ring.setup.withLook(lookClear),
      ),
    ];
    await pumpGallery(tester);
    expect(find.text('On your home screen'), findsOneWidget);
    expect(find.bySemanticsLabel('Ring'), findsNWidgets(3));

    await tester.tap(find.bySemanticsLabel('Ring').at(1));
    await tester.pumpAndSettle();
    expect(find.text('Add'), findsNothing);
    await choose(tester, 'White');

    final white = HomeWidget.ring.setup.withLook(lookWhite);
    expect(saved, [(8, white)]);
    expect(looks.value, isEmpty);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(drawn.last, (HomeWidget.ring, white));
  });

  testWidgets('a widget added while the app was away shows on return', (
    tester,
  ) async {
    await pumpGallery(tester);
    expect(find.text('On your home screen'), findsNothing);

    placed = [(id: 7, widget: HomeWidget.ring, setup: HomeWidget.ring.setup)];
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(find.text('On your home screen'), findsOneWidget);
  });

  testWidgets('one widget opened from the home screen saves to itself', (
    tester,
  ) async {
    await pump(
      tester,
      (tools) => WidgetSettingsApp(
        id: 7,
        widget: HomeWidget.glass,
        setup: HomeWidget.glass.setup,
        tools: tools,
        display: DisplaySettings(),
        locale: const Locale('ar'),
      ),
    );

    await choose(tester, 'التاريخ');

    expect(saved.single.$1, 7);
    expect(saved.single.$2.parts, contains(WidgetPart.date));
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('offers the four paintings by name', (tester) async {
    await pumpEditor(tester, HomeWidget.next);

    await choose(tester, 'Riyadh');

    expect(looks.value[HomeWidget.next]!.look, 'riyadh');
  });

  testWidgets('my colour opens two sliders; the colour saves when let go', (
    tester,
  ) async {
    await pumpEditor(tester, HomeWidget.next);
    expect(sliderOf('Colour'), findsNothing);

    await choose(tester, 'Pick a colour');
    final before = looks.value[HomeWidget.next]!.look;
    expect(colourOfLook(before), isNotNull);

    await drag(tester, 'Colour', -90);

    final after = looks.value[HomeWidget.next]!.look;
    expect(colourOfLook(after), isNotNull);
    expect(after, isNot(before));
    expect(drawn.last.$2.look, after);
  });

  testWidgets('a saved colour is still mine when the page opens again', (
    tester,
  ) async {
    looks.value = {HomeWidget.next: HomeWidget.next.setup.withLook('#2F62A0')};

    await pumpEditor(tester, HomeWidget.next);

    await reach(tester, sliderOf('Colour'));
    expect(sliderOf('Shade'), findsOneWidget);
    expect(looks.value[HomeWidget.next]!.look, '#2F62A0');
  });

  testWidgets('adds the widget with its look', (tester) async {
    final clear = HomeWidget.list.setup.withLook(lookClear);
    looks.value = {HomeWidget.list: clear};
    await pumpEditor(tester, HomeWidget.list);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(added, [(HomeWidget.list, clear)]);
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
