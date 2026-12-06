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
            child: SkyPainting(painting: painting),
          ),
        ),
      ),
    );
    return tester.getRect(find.byType(Image));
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
      // Never squashed or stretched.
      expect(picture.height / picture.width, closeTo(paintingAspect, 0.01));
    });
  }

  for (final (name, size, statusBar) in [
    ('a tall phone (your front screen)', const Size(411, 960), 39.0),
    ('a small phone', const Size(360, 640), 24.0),
  ]) {
    testWidgets("on $name, Riyadh's skyline and palaces fit whole between "
        'the countdown and the times', (tester) async {
      final picture = await paintedOn(
        tester,
        riyadhPainting,
        size,
        top: statusBar,
      );
      final (skyline, palaces) = subjectOf(riyadhPainting, picture);

      expect(picture.top, lessThanOrEqualTo(0));
      expect(picture.left, lessThanOrEqualTo(0));
      expect(picture.right, greaterThanOrEqualTo(size.width));
      expect(skyline, greaterThan(statusBar + countdownFootBelowStatusBar));
      expect(palaces, lessThan(statusBar + timesTopBelowStatusBar));
      expect(picture.height / picture.width, closeTo(paintingAspect, 0.01));
    });
  }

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
