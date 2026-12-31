import 'package:flutter/material.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/screens/sky_painting.dart';

/// The font for Arabic (Readex Pro, SIL Open Font License; the licence ships
/// with it in assets/fonts/readex_pro). English keeps the phone's own font:
/// Readex Pro is only the fallback, so only the Arabic letters the phone's
/// font lacks are drawn in it.
const appFont = 'ReadexPro';

/// The app's look for [colour] in [brightness]. [wallpaper] is the phone's
/// own colour scheme, used for AppColour.wallpaper when the phone gives one
/// (Android 12+); otherwise that choice looks like Warm. Only the sky styles
/// (Plain sky and the paintings) carry [SkyColours].
ThemeData appTheme(
  AppColour colour,
  Brightness brightness,
  ColorScheme? wallpaper,
) {
  final dark = brightness == Brightness.dark;
  final scheme = switch (colour) {
    AppColour.sky ||
    AppColour.valley ||
    AppColour.riyadh ||
    AppColour.alGhat ||
    AppColour.alGhatRoad => _skyScheme(dark: dark),
    AppColour.wallpaper when wallpaper != null => wallpaper,
    AppColour.warm || AppColour.wallpaper => _warmScheme(dark: dark),
  };
  final base = ThemeData(
    colorScheme: scheme,
    fontFamilyFallback: const [appFont],
    // Flat cards with large, soft corners, set apart by colour, not shadow.
    cardTheme: const CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
    ),
    extensions: [
      if (colour
          case AppColour.sky ||
              AppColour.valley ||
              AppColour.riyadh ||
              AppColour.alGhat ||
              AppColour.alGhatRoad)
        (dark ? _darkSky : _lightSky).copyWith(painting: stylePainting(colour)),
    ],
  );
  return base.copyWith(
    textTheme: _weighted(base.textTheme),
    primaryTextTheme: _weighted(base.primaryTextTheme),
  );
}

/// Valley's painting: a valley and its small town at dawn. The town runs
/// from the minaret's tip to the lowest houses (measured on the file).
const Painting valleyPainting = (
  asset: 'assets/backgrounds/valley.jpg',
  subjectTop: 0.433,
  subjectBottom: 0.49,
  ground: Colors.black,
);

/// Riyadh's painting at dusk, drawn zoomed out: from the Kingdom Centre's
/// tip to the foot of Diriyah's palace walls (measured on the file).
const Painting riyadhPainting = (
  asset: 'assets/backgrounds/riyadh.jpg',
  subjectTop: 0.4263,
  subjectBottom: 0.6042,
  ground: Colors.black,
);

/// Al Ghat's desert at sunset: from the top of the Tuwaiq escarpment to the
/// line of palms in front of it (measured on the file).
const Painting alGhatPainting = (
  asset: 'assets/backgrounds/al_ghat.jpg',
  subjectTop: 0.453,
  subjectBottom: 0.53,
  ground: Colors.black,
);

/// The road up through the cut in the ridge above Al Ghat, just after
/// sunset: from the ridge's flat top (its masts stand up beside the
/// countdown) to a strip of ground below the bridge, so the bridge keeps
/// clear of the words under it (measured on the file). Its road carries on
/// down the page.
const Painting alGhatRoadPainting = (
  asset: 'assets/backgrounds/al_ghat_road.jpg',
  subjectTop: 0.4622,
  subjectBottom: 0.644,
  ground: Color(0xFF22263A),
);

/// [colour]'s painting behind the Times tab, all day; null for a style with
/// none.
Painting? stylePainting(AppColour colour) => switch (colour) {
  AppColour.valley => valleyPainting,
  AppColour.riyadh => riyadhPainting,
  AppColour.alGhat => alGhatPainting,
  AppColour.alGhatRoad => alGhatRoadPainting,
  AppColour.sky || AppColour.warm || AppColour.wallpaper => null,
};

/// [sky] near the horizon: a little lighter, as a real sky is, while white
/// words still read on it.
Color skyNearHorizon(Color sky) => Color.lerp(sky, Colors.white, 0.18)!;

/// Sky: calm colours grown from a clear noon blue, on a quiet neutral
/// ground.
ColorScheme _skyScheme({required bool dark}) =>
    ColorScheme.fromSeed(
      seedColor: const Color(0xFF2F62A0),
      brightness: dark ? Brightness.dark : Brightness.light,
    ).copyWith(
      surface: dark ? const Color(0xFF0E121A) : const Color(0xFFF3F6F9),
      onSurface: dark ? const Color(0xFFE6EAF0) : const Color(0xFF18202B),
    );

/// Warm: a warm grey ground, white cards, ink text, and one green kept for
/// what you can tap.
ColorScheme _warmScheme({required bool dark}) =>
    ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F7A62),
      brightness: dark ? Brightness.dark : Brightness.light,
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    ).copyWith(
      primary: dark ? const Color(0xFF4FBF9F) : const Color(0xFF0F7A62),
      onPrimary: dark ? const Color(0xFF00382A) : Colors.white,
      surface: dark ? const Color(0xFF141312) : const Color(0xFFF3F1EE),
      surfaceContainerLow: dark ? const Color(0xFF1F1E1C) : Colors.white,
      onSurface: dark ? const Color(0xFFEEEBE6) : const Color(0xFF1C1B1A),
    );

/// Sky's colours: behind the countdown (and the tabs above it), the colour
/// of the sky for the time whose part of the day it is. White text is easy
/// to read on every one (4.5:1 or more).
@immutable
class SkyColours extends ThemeExtension<SkyColours> {
  const SkyColours({
    required this.night,
    required this.fajr,
    required this.morning,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    this.painting,
  });

  /// Before Fajr.
  final Color night;
  final Color fajr;

  /// After sunrise, until Dhuhr.
  final Color morning;
  final Color dhuhr;
  final Color asr;
  final Color maghrib;
  final Color isha;

  /// The painting behind the Times tab all day; null for Plain sky, which
  /// shows the colours instead.
  final Painting? painting;

  /// The sky while it is [now]'s time; null is the night before Fajr.
  Color at(Prayer? now) => switch (now) {
    null => night,
    Prayer.fajr => fajr,
    Prayer.sunrise => morning,
    Prayer.dhuhr => dhuhr,
    Prayer.asr => asr,
    Prayer.maghrib => maghrib,
    Prayer.isha => isha,
  };

  // The colours are fixed for each theme; only the painting changes.
  @override
  SkyColours copyWith({Painting? painting}) => SkyColours(
    night: night,
    fajr: fajr,
    morning: morning,
    dhuhr: dhuhr,
    asr: asr,
    maghrib: maghrib,
    isha: isha,
    painting: painting ?? this.painting,
  );

  // Light and dark blend smoothly when the theme changes.
  @override
  SkyColours lerp(SkyColours? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return SkyColours(
      night: mix(night, other.night),
      fajr: mix(fajr, other.fajr),
      morning: mix(morning, other.morning),
      dhuhr: mix(dhuhr, other.dhuhr),
      asr: mix(asr, other.asr),
      maghrib: mix(maghrib, other.maghrib),
      isha: mix(isha, other.isha),
      painting: t < 0.5 ? painting : other.painting,
    );
  }
}

/// Indigo night, blue dawn, hazy morning, clear noon, low golden sun,
/// sunset red and violet dusk.
const _lightSky = SkyColours(
  night: Color(0xFF1F2547),
  fajr: Color(0xFF3D5A8A),
  morning: Color(0xFF4A7598),
  dhuhr: Color(0xFF2F62A0),
  asr: Color(0xFF7E6033),
  maghrib: Color(0xFF9A4632),
  isha: Color(0xFF3A2F5E),
);

/// The same skies, deeper, for the dark theme.
const _darkSky = SkyColours(
  night: Color(0xFF141831),
  fajr: Color(0xFF2A3F63),
  morning: Color(0xFF2E4A63),
  dhuhr: Color(0xFF1F4170),
  asr: Color(0xFF5A4425),
  maghrib: Color(0xFF6E3224),
  isha: Color(0xFF282042),
);

/// How long Sky takes to change colour at a new prayer: a slow fade, or at
/// once when the phone's animations are off.
Duration skyFade(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 600);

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
