import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/screens/app_theme.dart';

import 'saved_setting_test.dart' show storageWith;

void main() {
  group('AppColour.widgetColours', () {
    test("teal keeps the widgets' own colours; wallpaper is read by the "
        'widget itself', () {
      expect(AppColour.teal.widgetColours, isNull);
      expect(AppColour.wallpaper.widgetColours, isNull);
    });

    test('any other colour gives a dark card and a light pill', () {
      for (final colour in [
        AppColour.blue,
        AppColour.green,
        AppColour.purple,
        AppColour.amber,
      ]) {
        final colours = colour.widgetColours!;
        expect(Color(colours.card).computeLuminance(), lessThan(0.1));
        expect(Color(colours.pill).computeLuminance(), greaterThan(0.6));
        expect(Color(colours.onPill).computeLuminance(), lessThan(0.1));
      }
    });

    test('each colour looks different', () {
      final cards = {
        for (final colour in AppColour.values) colour.widgetColours?.card,
      }..remove(null);
      expect(cards, hasLength(4));
    });
  });

  group('appTheme', () {
    final wallpaper = ColorScheme.fromSeed(seedColor: Colors.pink);

    test("uses the phone's wallpaper colours when it gives them", () {
      final theme = appTheme(AppColour.wallpaper, Brightness.light, wallpaper);

      expect(theme.colorScheme.primary, wallpaper.primary);
    });

    test('is teal where the phone gives no wallpaper colours', () {
      expect(
        appTheme(AppColour.wallpaper, Brightness.light, null).colorScheme,
        appTheme(AppColour.teal, Brightness.light, null).colorScheme,
      );
    });

    test('grows from the chosen colour, light or dark', () {
      final theme = appTheme(AppColour.blue, Brightness.dark, wallpaper);

      expect(theme.brightness, Brightness.dark);
      expect(
        theme.colorScheme.primary,
        ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        ).primary,
      );
    });

    test("keeps the phone's own font for English, and uses Readex Pro only "
        'for the Arabic letters it lacks', () {
      final body = appTheme(
        AppColour.teal,
        Brightness.dark,
        null,
      ).textTheme.bodyMedium;

      expect(body?.fontFamily, isNot(appFont));
      expect(body?.fontFamilyFallback, contains(appFont));
    });

    test("follows the phone's Bold Text setting, which the Arabic font only "
        'shows when told', () {
      final bold = withBoldText(
        appTheme(AppColour.teal, Brightness.dark, null),
      );

      for (final style in [
        bold.textTheme.bodyMedium,
        bold.textTheme.titleLarge,
      ]) {
        expect(style?.fontWeight, FontWeight.w700);
        expect(style?.fontVariations, [const FontVariation('wght', 700)]);
      }
    });

    test('keeps the chosen colour rich: the header card is the colour '
        'itself, not a washed-out tint', () {
      final card = appTheme(
        AppColour.teal,
        Brightness.dark,
        null,
      ).colorScheme.primaryContainer;

      expect(HSVColor.fromColor(card).saturation, greaterThan(0.5));
    });
  });

  group('DisplaySettings', () {
    test('starts following the phone, in teal, with every prayer and '
        'midnight shown, and the other worked-out times hidden', () async {
      for (final display in [
        DisplaySettings(),
        DisplaySettings.saved(await storageWith({})),
      ]) {
        expect(display.themeMode.value, ThemeMode.system);
        expect(display.colour.value, AppColour.teal);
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
        ..colour.value = AppColour.green
        ..clock.value = ClockFormat.twelveHour
        ..hiddenTimes.value = {Prayer.sunrise}
        ..hiddenExtras.value = {ExtraTime.imsak};

      final again = DisplaySettings.saved(storage);

      expect(again.themeMode.value, ThemeMode.dark);
      expect(again.colour.value, AppColour.green);
      expect(again.clock.value, ClockFormat.twelveHour);
      expect(again.hiddenTimes.value, {Prayer.sunrise});
      expect(again.hiddenExtras.value, {ExtraTime.imsak});
    });
  });
}
