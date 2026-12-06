import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/sky_painting.dart';

void main() {
  /// The painting on a screen [size] (logical pixels) whose status bar is
  /// [top] tall.
  Future<Rect> paintedOn(
    WidgetTester tester,
    Size size, {
    double top = 24,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(top: top);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: SkyPainting(asset: skyPictureFajr)),
    );
    return tester.getRect(find.byType(Image));
  }

  for (final (name, size) in [
    ('a tall phone (your front screen)', const Size(411, 960)),
    ('a small phone', const Size(360, 640)),
    ('your phone unfolded', const Size(750, 832)),
    ('a phone turned sideways', const Size(800, 360)),
  ]) {
    testWidgets('on $name, covers the whole screen with its horizon just '
        'under the countdown', (tester) async {
      final picture = await paintedOn(tester, size);

      // No gaps: the painting reaches every edge.
      expect(picture.top, lessThanOrEqualTo(0));
      expect(picture.left, lessThanOrEqualTo(0));
      expect(picture.right, greaterThanOrEqualTo(size.width));
      expect(picture.bottom, greaterThanOrEqualTo(size.height));
      // Its horizon lands at the same place under the countdown everywhere.
      final horizon = picture.top + skyPictureHorizon * picture.height;
      expect(horizon, closeTo(24 + skyHorizonBelowStatusBar, 1));
      // Never squashed or stretched.
      expect(picture.height / picture.width, closeTo(skyPictureAspect, 0.01));
    });
  }
}
