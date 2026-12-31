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
    testWidgets("on $name, Riyadh spans the width, its skyline and palaces "
        'whole between the countdown and the times', (tester) async {
      final picture = await paintedOn(
        tester,
        riyadhPainting,
        size,
        top: statusBar,
      );
      final (skyline, palaces) = subjectOf(riyadhPainting, picture);

      expect(picture.top, lessThanOrEqualTo(0));
      // The whole width, with no blurred sides (the painting itself is
      // zoomed out).
      expect(picture.left, lessThanOrEqualTo(0));
      expect(picture.right, greaterThanOrEqualTo(size.width));
      expect(find.byType(ImageFiltered), findsNothing);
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
    expect(skyline - marks.countdownFoot, greaterThanOrEqualTo(20));
    expect(palaces, lessThan(marks.timesTop));
  });

  for (final (name, painting) in [
    ('Riyadh', riyadhPainting),
    ('Al Ghat road', alGhatRoadPainting),
  ]) {
    testWidgets("$name fades into its own ground's colour where it stops short "
        'of the bottom, so no edge shows', (tester) async {
      final picture = await paintedOn(
        tester,
        painting,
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
      expect(fade.colors.last, painting.ground);
      // ...which carries on to the bottom of the page.
      expect(
        tester
            .widget<ColoredBox>(
              find.descendant(
                of: find.byType(SkyPainting),
                matching: find.byType(ColoredBox),
              ),
            )
            .color,
        painting.ground,
      );
    });
  }

  test("Al Ghat road's ground is evening asphalt, never black, and white "
      'words read on it', () {
    final ground = alGhatRoadPainting.ground;

    expect(ground.computeLuminance(), greaterThan(0.01));
    expect(1.05 / (ground.computeLuminance() + 0.05), greaterThan(7));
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
