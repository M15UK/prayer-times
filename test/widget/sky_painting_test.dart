import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/sky_painting.dart';

void main() {
  /// [painting] on a screen [size] (logical pixels) whose status bar is
  /// [top] tall, with the phone's text at [textScale].
  Future<Rect> paintedOn(
    WidgetTester tester,
    Painting painting,
    Size size, {
    double top = 24,
    double textScale = 1,
    PaintingMarks? marks,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(top: top);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: SkyPainting(painting: painting, marks: marks),
          ),
        ),
      ),
    );
    return tester.getRect(find.byKey(paintingKey));
  }

  /// Where [painting]'s subject starts and ends on screen, drawn as
  /// [picture].
  (double, double) subjectOf(Painting painting, Rect picture) => (
    picture.top + painting.subjectTop * picture.height,
    picture.top + painting.subjectBottom * picture.height,
  );

  for (final (name, size) in [
    ('a tall phone (your front screen)', const Size(411, 960)),
    ('a small phone', const Size(360, 640)),
    ('your phone unfolded', const Size(750, 832)),
    ('a phone turned sideways', const Size(800, 360)),
  ]) {
    testWidgets('on $name, Valley covers the whole screen with its town '
        'just under the countdown', (tester) async {
      final picture = await paintedOn(tester, valleyPainting, size);
      final (town, _) = subjectOf(valleyPainting, picture);

      // No gaps: the painting reaches every edge.
      expect(picture.top, lessThanOrEqualTo(0));
      expect(picture.left, lessThanOrEqualTo(0));
      expect(picture.right, greaterThanOrEqualTo(size.width));
      expect(picture.bottom, greaterThanOrEqualTo(size.height));
      // The town lands at the same place under the countdown everywhere.
      expect(town, closeTo(24 + paintingSubjectBelowStatusBar, 1));
      // Never squashed or stretched, and spanning the width: no soft sides.
      expect(picture.height / picture.width, closeTo(paintingAspect, 0.01));
      expect(find.byType(ImageFiltered), findsNothing);
    });
  }

  for (final (name, size, statusBar) in [
    ('a tall phone (your front screen)', const Size(411, 960), 39.0),
    ('a small phone', const Size(360, 640), 24.0),
  ]) {
    testWidgets("on $name, Riyadh is zoomed out, its skyline and palaces "
        'whole between the countdown and the times, with soft sides', (
      tester,
    ) async {
      final picture = await paintedOn(
        tester,
        riyadhPainting,
        size,
        top: statusBar,
      );
      final (skyline, palaces) = subjectOf(riyadhPainting, picture);

      expect(picture.top, lessThanOrEqualTo(0));
      // Narrower than the screen, in the middle, and a soft copy of it
      // fills the sides.
      expect(picture.width, lessThan(size.width * 0.9));
      expect(picture.center.dx, closeTo(size.width / 2, 0.5));
      expect(find.byType(ImageFiltered), findsOneWidget);
      expect(skyline, greaterThan(statusBar + countdownFootBelowStatusBar));
      expect(palaces, lessThan(statusBar + timesTopBelowStatusBar));
      expect(picture.height / picture.width, closeTo(paintingAspect, 0.01));
    });
  }

  testWidgets('placed between where the countdown really ends and the times '
      "really begin on this phone's fonts", (tester) async {
    const marks = (countdownFoot: 214.0, timesTop: 420.0);
    final picture = await paintedOn(
      tester,
      riyadhPainting,
      const Size(411, 960),
      top: 39,
      marks: marks,
    );
    final (skyline, palaces) = subjectOf(riyadhPainting, picture);

    // A little under the countdown, not touching it.
    expect(skyline - marks.countdownFoot, greaterThanOrEqualTo(40));
    expect(palaces, lessThan(marks.timesTop));
  });

  testWidgets('fades into the black page where it stops short of the '
      'bottom, so no edge shows', (tester) async {
    final picture = await paintedOn(
      tester,
      riyadhPainting,
      const Size(411, 960),
      top: 39,
    );
    final fade = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => (box.decoration as BoxDecoration?)?.gradient)
        .whereType<LinearGradient>()
        .single;

    expect(picture.bottom, lessThan(960)); // stops short
    expect(fade.colors.first.a, 0);
    expect(fade.colors.last, Colors.black);
  });

  testWidgets('with large text, the town moves down with the bigger '
      'countdown, so they never meet', (tester) async {
    const size = Size(411, 960);
    final (normal, _) = subjectOf(
      valleyPainting,
      await paintedOn(tester, valleyPainting, size),
    );
    final (large, _) = subjectOf(
      valleyPainting,
      await paintedOn(tester, valleyPainting, size, textScale: 1.5),
    );

    expect(large - normal, greaterThan(40));
  });
}
