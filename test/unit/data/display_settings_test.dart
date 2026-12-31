import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/screens/app_theme.dart';

import 'saved_setting_test.dart' show storageWith;

/// How much darker one colour is than another (WCAG): 4.5 or more is easy
/// to read for normal text.
double contrast(Color a, Color b) {
  final (light, dark) = (a.computeLuminance(), b.computeLuminance());
  return light > dark
      ? (light + 0.05) / (dark + 0.05)
      : (dark + 0.05) / (light + 0.05);
}

void main() {
  /// Every part of the day Sky has a colour for: null is the night before
  /// Fajr, sunrise is the morning.
  const partsOfTheDay = <Prayer?>[null, ...Prayer.values];

  group('appTheme', () {
    test('every style has its own painting, in both themes', () {
      for (final brightness in Brightness.values) {
        final paintings = {
          for (final style in AppColour.values)
            appTheme(style, brightness).extension<SkyColours>()!.painting,
        };

        expect(paintings, hasLength(AppColour.values.length));
      }
    });

    test('Sky has its own colour for each part of the day, and white text '
        'is easy to read on every one, light or dark', () {
      for (final brightness in Brightness.values) {
        final sky = appTheme(
          AppColour.valley,
          brightness,
        ).extension<SkyColours>()!;
        final fields = [for (final part in partsOfTheDay) sky.at(part)];

        expect(fields.toSet(), hasLength(partsOfTheDay.length));
        for (final field in fields) {
          expect(contrast(Colors.white, field), greaterThan(4.5));
        }
      }
    });

    test("Sky's dark theme is darker than its light one at every part of "
        'the day', () {
      SkyColours sky(Brightness brightness) =>
          appTheme(AppColour.valley, brightness).extension<SkyColours>()!;

      for (final part in partsOfTheDay) {
        expect(
          sky(Brightness.dark).at(part).computeLuminance(),
          lessThan(sky(Brightness.light).at(part).computeLuminance()),
        );
      }
    });

    test("Sky's ground is a quiet neutral, easy to read on", () {
      final light = appTheme(AppColour.valley, Brightness.light);
      final dark = appTheme(AppColour.valley, Brightness.dark);

      expect(light.colorScheme.surface, const Color(0xFFF3F6F9));
      expect(dark.colorScheme.surface, const Color(0xFF0E121A));
      for (final theme in [light, dark]) {
        expect(
          contrast(theme.colorScheme.onSurface, theme.colorScheme.surface),
          greaterThan(4.5),
        );
      }
    });

    test("keeps the phone's own font for English, and uses Readex Pro only "
        'for the Arabic letters it lacks', () {
      final body = appTheme(
        AppColour.valley,
        Brightness.dark,
      ).textTheme.bodyMedium;

      expect(body?.fontFamily, isNot(appFont));
      expect(body?.fontFamilyFallback, contains(appFont));
    });

    test("follows the phone's Bold Text setting, which the Arabic font only "
        'shows when told', () {
      final bold = withBoldText(appTheme(AppColour.valley, Brightness.dark));

      for (final style in [
        bold.textTheme.bodyMedium,
        bold.textTheme.titleLarge,
      ]) {
        expect(style?.fontWeight, FontWeight.w700);
        expect(style?.fontVariations, [const FontVariation('wght', 700)]);
      }
    });
  });

  group('DisplaySettings', () {
    test('starts following the phone, in Valley, with every prayer and '
        'midnight shown, and the other worked-out times hidden', () async {
      for (final display in [
        DisplaySettings(),
        DisplaySettings.saved(await storageWith({})),
      ]) {
        expect(display.themeMode.value, ThemeMode.system);
        expect(display.colour.value, AppColour.valley);
        expect(display.clock.value, ClockFormat.phone);
        expect(display.hiddenTimes.value, isEmpty);
        expect(display.hiddenExtras.value, {
          ExtraTime.imsak,
          ExtraTime.suhoorEnd,
          ExtraTime.forbidden,
          ExtraTime.lastThird,
        });
      }
    });

    test('a style the app no longer has starts in Valley, and the ones it '
        'has are kept', () async {
      for (final (saved, starts) in [
        ('teal', AppColour.valley),
        ('sky', AppColour.valley),
        ('warm', AppColour.valley),
        ('wallpaper', AppColour.valley),
        ('riyadh', AppColour.riyadh),
        ('alGhatRoad', AppColour.alGhatRoad),
      ]) {
        final storage = await storageWith({'appColour': saved});

        expect(
          DisplaySettings.saved(storage).colour.value,
          starts,
          reason: saved,
        );
      }
    });

    test('keeps showing every worked-out time once the user has chosen '
        'to', () async {
      final storage = await storageWith({});
      DisplaySettings.saved(storage).hiddenExtras.value = {};

      expect(DisplaySettings.saved(storage).hiddenExtras.value, isEmpty);
    });

    test('remembers every choice the next time the app starts', () async {
      final storage = await storageWith({});
      DisplaySettings.saved(storage)
        ..themeMode.value = ThemeMode.dark
        ..colour.value = AppColour.riyadh
        ..clock.value = ClockFormat.twelveHour
        ..hiddenTimes.value = {Prayer.sunrise}
        ..hiddenExtras.value = {ExtraTime.imsak};

      final again = DisplaySettings.saved(storage);

      expect(again.themeMode.value, ThemeMode.dark);
      expect(again.colour.value, AppColour.riyadh);
      expect(again.clock.value, ClockFormat.twelveHour);
      expect(again.hiddenTimes.value, {Prayer.sunrise});
      expect(again.hiddenExtras.value, {ExtraTime.imsak});
    });
  });
}
