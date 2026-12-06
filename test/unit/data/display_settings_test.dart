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
    final wallpaper = ColorScheme.fromSeed(seedColor: Colors.pink);

    test("Wallpaper colours use the phone's own colours when it gives "
        'them', () {
      final theme = appTheme(AppColour.wallpaper, Brightness.light, wallpaper);

      expect(theme.colorScheme.primary, wallpaper.primary);
    });

    test('Wallpaper colours look like Warm where the phone gives none', () {
      for (final brightness in Brightness.values) {
        expect(
          appTheme(AppColour.wallpaper, brightness, null).colorScheme,
          appTheme(AppColour.warm, brightness, null).colorScheme,
        );
      }
    });

    test('Warm: white cards on a warm grey ground, and one green for what '
        'you can tap', () {
      final light = appTheme(AppColour.warm, Brightness.light, wallpaper);
      final dark = appTheme(AppColour.warm, Brightness.dark, wallpaper);

      expect(light.colorScheme.surface, const Color(0xFFF3F1EE));
      expect(light.colorScheme.surfaceContainerLow, const Color(0xFFFFFFFF));
      expect(light.colorScheme.primary, const Color(0xFF0F7A62));
      expect(dark.colorScheme.surface, const Color(0xFF141312));
      expect(dark.colorScheme.surfaceContainerLow, const Color(0xFF1F1E1C));
      expect(dark.colorScheme.primary, const Color(0xFF4FBF9F));
    });

    test('ink and the tap colour are easy to read in both Warm themes', () {
      for (final brightness in Brightness.values) {
        final colours = appTheme(AppColour.warm, brightness, null).colorScheme;

        expect(contrast(colours.onSurface, colours.surface), greaterThan(4.5));
        expect(
          contrast(colours.primary, colours.surfaceContainerLow),
          greaterThan(4.5),
        );
        expect(contrast(colours.onPrimary, colours.primary), greaterThan(4.5));
      }
    });

    test('only the sky styles have sky colours, and only the painted styles a '
        'painting', () {
      for (final brightness in Brightness.values) {
        expect(
          appTheme(AppColour.sky, brightness, null).extension<SkyColours>(),
          isA<SkyColours>().having((sky) => sky.painting, 'painting', isNull),
        );
        expect(
          appTheme(AppColour.valley, brightness, null).extension<SkyColours>(),
          isA<SkyColours>().having(
            (sky) => sky.painting,
            'painting',
            valleyPainting,
          ),
        );
        expect(
          appTheme(AppColour.warm, brightness, null).extension<SkyColours>(),
          isNull,
        );
        expect(
          appTheme(
            AppColour.wallpaper,
            brightness,
            wallpaper,
          ).extension<SkyColours>(),
          isNull,
        );
      }
    });

    test('Sky has its own colour for each part of the day, and white text '
        'is easy to read on every one, light or dark', () {
      for (final brightness in Brightness.values) {
        final sky = appTheme(
          AppColour.sky,
          brightness,
          null,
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
          appTheme(AppColour.sky, brightness, null).extension<SkyColours>()!;

      for (final part in partsOfTheDay) {
        expect(
          sky(Brightness.dark).at(part).computeLuminance(),
          lessThan(sky(Brightness.light).at(part).computeLuminance()),
        );
      }
    });

    test("Sky's ground is a quiet neutral, easy to read on", () {
      final light = appTheme(AppColour.sky, Brightness.light, null);
      final dark = appTheme(AppColour.sky, Brightness.dark, null);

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
        AppColour.sky,
        Brightness.dark,
        null,
      ).textTheme.bodyMedium;

      expect(body?.fontFamily, isNot(appFont));
      expect(body?.fontFamilyFallback, contains(appFont));
    });

    test("follows the phone's Bold Text setting, which the Arabic font only "
        'shows when told', () {
      final bold = withBoldText(appTheme(AppColour.sky, Brightness.dark, null));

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

    test('a colour saved before the styles (such as teal) starts in '
        'Valley, and Plain sky and wallpaper colours are kept', () async {
      expect(
        DisplaySettings.saved(await storageWith({'appColour': 'teal'}))
            .colour
            .value,
        AppColour.valley,
      );
      expect(
        DisplaySettings.saved(await storageWith({'appColour': 'sky'}))
            .colour
            .value,
        AppColour.sky,
      );
      expect(
        DisplaySettings.saved(await storageWith({'appColour': 'wallpaper'}))
            .colour
            .value,
        AppColour.wallpaper,
      );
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
        ..colour.value = AppColour.warm
        ..clock.value = ClockFormat.twelveHour
        ..hiddenTimes.value = {Prayer.sunrise}
        ..hiddenExtras.value = {ExtraTime.imsak};

      final again = DisplaySettings.saved(storage);

      expect(again.themeMode.value, ThemeMode.dark);
      expect(again.colour.value, AppColour.warm);
      expect(again.clock.value, ClockFormat.twelveHour);
      expect(again.hiddenTimes.value, {Prayer.sunrise});
      expect(again.hiddenExtras.value, {ExtraTime.imsak});
    });
  });
}
