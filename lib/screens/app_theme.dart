import 'package:flutter/material.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/screens/sky_painting.dart';

/// The font for Arabic (Readex Pro, SIL Open Font License; the licence ships
/// with it in assets/fonts/readex_pro). English keeps the phone's own font:
/// Readex Pro is only the fallback, so only the Arabic letters the phone's
/// font lacks are drawn in it.
const appFont = 'ReadexPro';

/// The app's look for [colour] in [brightness]: the same calm colours in every
/// style, with its painting in [SkyColours].
ThemeData appTheme(AppColour colour, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = ThemeData(
    colorScheme: _scheme(dark: dark),
    fontFamilyFallback: const [appFont],
    // Flat cards with large, soft corners, set apart by colour, not shadow.
    cardTheme: const CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
    ),
    extensions: [(dark ? _darkSky : _lightSky)(stylePainting(colour))],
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
  skyAsset: 'assets/backgrounds/valley_sky.jpg',
  subjectTop: 0.433,
  subjectBottom: 0.49,
  ground: Colors.black,
);

/// Riyadh's painting at dusk, drawn zoomed out: from the Kingdom Centre's
/// tip to the foot of Diriyah's palace walls (measured on the file).
const Painting riyadhPainting = (
  asset: 'assets/backgrounds/riyadh.jpg',
  skyAsset: 'assets/backgrounds/riyadh_sky.jpg',
  subjectTop: 0.4263,
  subjectBottom: 0.6042,
  ground: Colors.black,
);

/// Al Ghat's desert at sunset: from the top of the Tuwaiq escarpment to the
/// line of palms in front of it (measured on the file).
const Painting alGhatPainting = (
  asset: 'assets/backgrounds/al_ghat.jpg',
  skyAsset: 'assets/backgrounds/al_ghat_sky.jpg',
  subjectTop: 0.453,
  subjectBottom: 0.53,
  ground: Colors.black,
);

/// The road up through the cut in the ridge above Al Ghat, just after
/// sunset: from the ridge's flat top (its masts stand up beside the
/// countdown) to the foot of the bridge's deck, which stays just above the
/// words under it (measured on the file). Its road carries on down the page.
const Painting alGhatRoadPainting = (
  asset: 'assets/backgrounds/al_ghat_road.jpg',
  skyAsset: 'assets/backgrounds/al_ghat_road_sky.jpg',
  subjectTop: 0.4622,
  subjectBottom: 0.597,
  ground: Color(0xFF22263A),
);

/// [colour]'s painting behind the Times and Qibla tabs, all day.
Painting stylePainting(AppColour colour) => switch (colour) {
  AppColour.valley => valleyPainting,
  AppColour.riyadh => riyadhPainting,
  AppColour.alGhat => alGhatPainting,
  AppColour.alGhatRoad => alGhatRoadPainting,
};

/// Calm colours grown from a clear noon blue, on a quiet neutral ground.
ColorScheme _scheme({required bool dark}) =>
    ColorScheme.fromSeed(
      seedColor: const Color(0xFF2F62A0),
      brightness: dark ? Brightness.dark : Brightness.light,
    ).copyWith(
      surface: dark ? const Color(0xFF0E121A) : const Color(0xFFF3F6F9),
      onSurface: dark ? const Color(0xFFE6EAF0) : const Color(0xFF18202B),
    );

/// The style's painting, and the colour of the sky for the time whose part of
/// the day it is, for the open tab's icon on its white circle. The two read
/// easily on each other (4.5:1 or more).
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
    required this.painting,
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

  /// The painting behind the Times and Qibla tabs, all day.
  final Painting painting;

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
SkyColours _lightSky(Painting painting) => SkyColours(
  painting: painting,
  night: const Color(0xFF1F2547),
  fajr: const Color(0xFF3D5A8A),
  morning: const Color(0xFF4A7598),
  dhuhr: const Color(0xFF2F62A0),
  asr: const Color(0xFF7E6033),
  maghrib: const Color(0xFF9A4632),
  isha: const Color(0xFF3A2F5E),
);

/// The same skies, deeper, for the dark theme.
SkyColours _darkSky(Painting painting) => SkyColours(
  painting: painting,
  night: const Color(0xFF141831),
  fajr: const Color(0xFF2A3F63),
  morning: const Color(0xFF2E4A63),
  dhuhr: const Color(0xFF1F4170),
  asr: const Color(0xFF5A4425),
  maghrib: const Color(0xFF6E3224),
  isha: const Color(0xFF282042),
);

/// How long the painting takes to glide up to the sky for the Qibla tab, and
/// back: at once when the phone's animations are off.
Duration skyGlide(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 900);

/// How long the tabs' ground takes to come and go over the painting: a slow
/// fade, or at once when the phone's animations are off.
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

/// The dark glass of the cards over a painting, and the same where there is
/// no painting to show through.
const glass = Color(0x66101A33);
const solidGlass = Color(0xFF101A33);

/// The sun's gold, for what stands out on [glass].
const goldOnGlass = Color(0xFFFFD58A);

/// [size] for words on [glass]: the app's own font in both languages, at
/// [weight], or bold when the phone asks for bold text.
TextStyle? onGlass(
  BuildContext context,
  TextStyle? size,
  FontWeight weight, {
  Color ink = Colors.white,
}) => withWeight(
  size?.copyWith(fontFamily: appFont, color: ink, letterSpacing: 0),
  MediaQuery.boldTextOf(context) ? FontWeight.w700 : weight,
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
