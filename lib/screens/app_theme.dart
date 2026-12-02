import 'package:flutter/material.dart';

import 'package:prayer_times/data/app_colour.dart';

/// The font for Arabic (Readex Pro, SIL Open Font License; the licence ships
/// with it in assets/fonts/readex_pro). English keeps the phone's own font:
/// Readex Pro is only the fallback, so only the Arabic letters the phone's
/// font lacks are drawn in it.
const appFont = 'ReadexPro';

/// The app's look for [colour] in [brightness]. [wallpaper] is the phone's
/// own colour scheme, used for AppColour.wallpaper when the phone gives one
/// (Android 12+); otherwise that choice is teal. Chosen colours stay rich
/// ("fidelity"): the header card is the colour itself, not a pale tint.
ThemeData appTheme(
  AppColour colour,
  Brightness brightness,
  ColorScheme? wallpaper,
) {
  final scheme = colour == AppColour.wallpaper && wallpaper != null
      ? wallpaper
      : ColorScheme.fromSeed(
          seedColor: colour.seed,
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        );
  final base = ThemeData(
    colorScheme: scheme,
    fontFamilyFallback: const [appFont],
  );
  return base.copyWith(
    textTheme: _weighted(base.textTheme),
    primaryTextTheme: _weighted(base.primaryTextTheme),
  );
}

/// [style] at [weight]. The font is a variable font, which Flutter only
/// draws heavier when the weight is also set as a font variation.
TextStyle? withWeight(TextStyle? style, FontWeight weight) => style?.copyWith(
  fontWeight: weight,
  fontVariations: [FontVariation.weight(weight.value.toDouble())],
);

TextStyle? _matchWeight(TextStyle? style) =>
    withWeight(style, style?.fontWeight ?? FontWeight.w400);

/// Every style in [theme] drawn at the weight it asks for.
TextTheme _weighted(TextTheme theme) => TextTheme(
  displayLarge: _matchWeight(theme.displayLarge),
  displayMedium: _matchWeight(theme.displayMedium),
  displaySmall: _matchWeight(theme.displaySmall),
  headlineLarge: _matchWeight(theme.headlineLarge),
  headlineMedium: _matchWeight(theme.headlineMedium),
  headlineSmall: _matchWeight(theme.headlineSmall),
  titleLarge: _matchWeight(theme.titleLarge),
  titleMedium: _matchWeight(theme.titleMedium),
  titleSmall: _matchWeight(theme.titleSmall),
  bodyLarge: _matchWeight(theme.bodyLarge),
  bodyMedium: _matchWeight(theme.bodyMedium),
  bodySmall: _matchWeight(theme.bodySmall),
  labelLarge: _matchWeight(theme.labelLarge),
  labelMedium: _matchWeight(theme.labelMedium),
  labelSmall: _matchWeight(theme.labelSmall),
);

/// [theme] with every style bold, for the phone's Bold Text setting: the
/// Arabic font is a variable font, so it only draws bolder when told.
ThemeData withBoldText(ThemeData theme) {
  TextStyle? bold(TextStyle? style) => withWeight(style, FontWeight.w700);
  TextTheme bolded(TextTheme t) => TextTheme(
    displayLarge: bold(t.displayLarge),
    displayMedium: bold(t.displayMedium),
    displaySmall: bold(t.displaySmall),
    headlineLarge: bold(t.headlineLarge),
    headlineMedium: bold(t.headlineMedium),
    headlineSmall: bold(t.headlineSmall),
    titleLarge: bold(t.titleLarge),
    titleMedium: bold(t.titleMedium),
    titleSmall: bold(t.titleSmall),
    bodyLarge: bold(t.bodyLarge),
    bodyMedium: bold(t.bodyMedium),
    bodySmall: bold(t.bodySmall),
    labelLarge: bold(t.labelLarge),
    labelMedium: bold(t.labelMedium),
    labelSmall: bold(t.labelSmall),
  );
  return theme.copyWith(
    textTheme: bolded(theme.textTheme),
    primaryTextTheme: bolded(theme.primaryTextTheme),
  );
}
