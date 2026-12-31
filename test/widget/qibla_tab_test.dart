import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/compass.dart';
import 'package:prayer_times/data/place.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/qibla_notice.dart';
import 'package:prayer_times/screens/qibla_ring.dart';
import 'package:prayer_times/screens/qibla_tab.dart';

void main() {
  late StreamController<CompassReading> compass;
  late int buzzes;

  setUp(() {
    compass = StreamController.broadcast(sync: true);
    buzzes = 0;
  });
  tearDown(() => compass.close());

  /// The Qibla tab in London, whose Qibla is 119° from north.
  Future<void> pumpTab(
    WidgetTester tester, {
    String language = 'en',
    Size screen = const Size(411, 850),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: QiblaTab(
            at: london.point,
            place: 'London',
            compass: (_) => compass.stream,
            buzz: () async => buzzes++,
            onSky: false,
          ),
        ),
      ),
    );
  }

  Future<void> face(
    WidgetTester tester,
    double heading, {
    bool isWeak = false,
    bool isDisturbed = false,
  }) async {
    compass.add((heading: heading, isWeak: isWeak, isDisturbed: isDisturbed));
    await tester.pump();
  }

  QiblaRing ring(WidgetTester tester) => tester.widget(find.byType(QiblaRing));

  testWidgets('says which way to turn, and how far', (tester) async {
    await pumpTab(tester);

    await face(tester, 85);
    expect(find.text('Turn right'), findsOneWidget);
    expect(find.text('34°'), findsOneWidget);

    await face(tester, 150);
    expect(find.text('Turn left'), findsOneWidget);
    expect(find.text('31°'), findsOneWidget);
  });

  testWidgets('turns the ring with the phone', (tester) async {
    await pumpTab(tester);
    await face(tester, 85);

    expect(ring(tester).heading, 85);
    expect(ring(tester).turn, closeTo(34, 0.1));
    expect(ring(tester).isFacing, isFalse);
  });

  testWidgets('says so and buzzes once on facing the Qibla, and again only '
      'after turning away', (tester) async {
    await pumpTab(tester);
    await face(tester, 100);
    expect(buzzes, 0);

    await face(tester, 118);
    expect(find.text('Facing'), findsOneWidget);
    expect(find.text('Qibla'), findsOneWidget);
    expect(ring(tester).isFacing, isTrue);
    await face(tester, 122); // a shaky hand
    await face(tester, 119);
    expect(buzzes, 1);

    await face(tester, 90);
    await face(tester, 119);
    expect(buzzes, 2);
  });

  testWidgets('names the place, the direction and the distance', (
    tester,
  ) async {
    await pumpTab(tester);
    await face(tester, 85);

    expect(find.text('London'), findsOneWidget);
    expect(find.text('119° from north, 4,794 km to Makkah'), findsOneWidget);
  });

  testWidgets('in Arabic, in Arabic words, letters and numerals', (
    tester,
  ) async {
    await pumpTab(tester, language: 'ar');
    await face(tester, 85);

    expect(find.text('استدر يمينا'), findsOneWidget);
    expect(find.text('٣٤°'), findsOneWidget);
    expect(find.textContaining('١١٩°'), findsOneWidget);
    expect(ring(tester).letters, ['ش', 'ق', 'ج', 'غ']);
  });

  testWidgets('asks to calibrate a weak compass, and stops once it is '
      'steady', (tester) async {
    await pumpTab(tester);
    await face(tester, 85, isWeak: true);
    expect(
      find.descendant(
        of: find.byType(QiblaNotice),
        matching: find.text('Move your device in a figure of eight'),
      ),
      findsOneWidget,
    );

    await face(tester, 85);
    expect(find.text('Move your device in a figure of eight'), findsNothing);
  });

  testWidgets('where metal nearby pulls the compass, a warning stands between '
      'the number and the ring, and the way and the buzz still work', (
    tester,
  ) async {
    // Wide enough for the tests' own font, which is far wider than a phone's.
    await pumpTab(tester, screen: const Size(700, 1000));
    await face(tester, 85);
    final before = tester.getRect(find.byType(QiblaRing));
    expect(find.byType(QiblaNotice), findsNothing);

    await face(tester, 85, isDisturbed: true);
    final notice = tester.getRect(find.byType(QiblaNotice));
    expect(find.text('The compass may be wrong here'), findsOneWidget);
    expect(find.text('Metal nearby is pulling it'), findsOneWidget);
    expect(
      notice.top,
      greaterThanOrEqualTo(tester.getRect(find.text('34°')).bottom),
    );
    expect(notice.bottom, lessThanOrEqualTo(before.top));
    // Nothing jumps as it comes and goes.
    expect(tester.getRect(find.byType(QiblaRing)), before);
    expect(find.text('Turn right'), findsOneWidget);

    await face(tester, 119, isDisturbed: true);
    expect(find.text('Facing'), findsOneWidget);
    expect(ring(tester).isFacing, isTrue);
    expect(buzzes, 1);

    await face(tester, 85);
    expect(find.byType(QiblaNotice), findsNothing);
  });

  testWidgets('screen readers hear the warning as it comes', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpTab(tester);
    await face(tester, 85, isDisturbed: true);
    await tester.pump(const Duration(seconds: 1)); // the page fades in

    expect(
      tester.getSemantics(find.byType(QiblaNotice)),
      isSemantics(
        label:
            'The compass may be wrong here\n'
            'Metal nearby is pulling it',
        isLiveRegion: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('on a phone with no compass, shows the direction from north', (
    tester,
  ) async {
    await pumpTab(tester);
    compass.addError(Exception('no compass'));
    await tester.pump();

    expect(find.text('This device has no compass'), findsOneWidget);
    expect(find.text('From north'), findsOneWidget);
    expect(find.text('119°'), findsOneWidget);
    expect(ring(tester).heading, 0); // a map, north at the top
    expect(buzzes, 0);
  });

  testWidgets('rests the compass while the app is out of sight', (
    tester,
  ) async {
    await pumpTab(tester);
    expect(compass.hasListener, isTrue);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(compass.hasListener, isFalse);

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(compass.hasListener, isTrue);
  });

  for (final (name, screen, textScale) in [
    ('a small phone', const Size(320, 480), 1.0),
    ('a phone turned sideways', const Size(800, 300), 1.0),
    ('an unfolded phone', const Size(750, 760), 1.0),
    ('the largest text', const Size(360, 640), 2.0),
  ]) {
    testWidgets('fits $name', (tester) async {
      await pumpTab(tester, screen: screen, textScale: textScale);
      for (final isDisturbed in [false, true]) {
        await face(tester, 85, isDisturbed: isDisturbed);

        expect(tester.takeException(), isNull); // no overflow
      }
      expect(tester.getSize(find.byType(QiblaRing)).width, greaterThan(199));
    });
  }
}
