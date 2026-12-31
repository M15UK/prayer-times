import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/choice_section.dart';

/// The styles in the order they are offered: the paintings first.
const _styles = [
  AppColour.valley,
  AppColour.riyadh,
  AppColour.alGhat,
  AppColour.alGhatRoad,
  AppColour.sky,
  AppColour.warm,
  AppColour.wallpaper,
];

/// The space between the previews.
const _gap = 12.0;

/// The narrowest a preview gets before a row holds fewer of them.
const _previewWidth = 120.0;

/// [colour]'s name in the app's language.
String styleName(AppLocalizations text, AppColour colour) => switch (colour) {
  AppColour.valley => text.colourValley,
  AppColour.riyadh => text.colourRiyadh,
  AppColour.alGhat => text.colourAlGhat,
  AppColour.alGhatRoad => text.colourAlGhatRoad,
  AppColour.sky => text.colourSky,
  AppColour.warm => text.colourWarm,
  AppColour.wallpaper => text.colourWallpaper,
};

/// The Style choice: a small preview of the Times tab in each style, with
/// its name underneath, saved into [setting] the moment one is tapped.
class StylePicker extends StatelessWidget {
  const StylePicker({super.key, required this.setting});

  final ValueNotifier<AppColour> setting;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // The phone's own colours, for Wallpaper colours' preview.
    return DynamicColorBuilder(
      builder: (lightWallpaper, darkWallpaper) => ValueListenableBuilder(
        valueListenable: setting,
        builder: (context, chosen, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(text.colour),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: LayoutBuilder(
                builder: (context, space) {
                  // Three to a row on a phone, more on a wide screen.
                  final perRow = (space.maxWidth / _previewWidth).floor().clamp(
                    3,
                    _styles.length,
                  );
                  final width = (space.maxWidth - _gap * (perRow - 1)) / perRow;
                  return Wrap(
                    spacing: _gap,
                    runSpacing: _gap,
                    children: [
                      for (final style in _styles)
                        _StyleOption(
                          style: style,
                          name: styleName(text, style),
                          chosen: style == chosen,
                          width: width,
                          wallpaper: dark ? darkWallpaper : lightWallpaper,
                          onTap: () => setting.value = style,
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One style: its preview, ringed when chosen, and its name.
class _StyleOption extends StatelessWidget {
  const _StyleOption({
    required this.style,
    required this.name,
    required this.chosen,
    required this.width,
    required this.wallpaper,
    required this.onTap,
  });

  final AppColour style;
  final String name;
  final bool chosen;
  final double width;
  final ColorScheme? wallpaper;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colours = theme.colorScheme;
    return SizedBox(
      width: width,
      // Screen readers hear one choice among the others: its name, and
      // whether it is the chosen one.
      child: MergeSemantics(
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          checked: chosen,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Column(
                children: [
                  Stack(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: chosen
                                ? colours.primary
                                : colours.outlineVariant,
                            width: chosen ? 3 : 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: StylePreview(
                            style: style,
                            wallpaper: wallpaper,
                          ),
                        ),
                      ),
                      // A tick as well as the ring, so the choice never rests
                      // on colour alone.
                      if (chosen)
                        PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colours.surface,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check_circle,
                              color: colours.primary,
                              size: 22,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: chosen ? colours.primary : colours.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small Times tab in [style]: its background, the countdown at the top
/// and the times below, drawn as lines. [wallpaper] is the phone's own
/// colours, for Wallpaper colours.
class StylePreview extends StatelessWidget {
  const StylePreview({super.key, required this.style, this.wallpaper});

  final AppColour style;
  final ColorScheme? wallpaper;

  @override
  Widget build(BuildContext context) {
    final look = appTheme(style, Theme.of(context).brightness, wallpaper);
    final colours = look.colorScheme;
    final sky = look.extension<SkyColours>();
    final picture = sky?.painting;
    // On a painting, the whole page is the picture and the words are white.
    // On Plain sky, the countdown sits on the noon sky; on the others, on
    // the style's quiet card colour.
    final band = picture != null
        ? Colors.transparent
        : sky?.at(Prayer.dhuhr) ?? colours.surfaceContainerLow;
    final countdownInk = sky != null ? Colors.white : colours.onSurface;
    final timesInk = picture != null ? Colors.white : colours.onSurface;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: 9 / 19.5,
          child: LayoutBuilder(
            builder: (context, size) {
              final w = size.maxWidth;
              return Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: picture?.ground ?? colours.surface),
                  if (picture != null)
                    Image.asset(
                      picture.asset,
                      fit: BoxFit.cover,
                      // The town just under the countdown, as on the tab.
                      alignment: const Alignment(0, -0.3),
                      cacheWidth: (w * MediaQuery.devicePixelRatioOf(context))
                          .ceil(),
                    ),
                  Column(
                    children: [
                      ColoredBox(
                        color: band,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(0, w * .14, 0, w * .1),
                          child: Center(
                            child: Column(
                              children: [
                                _Line(w * .3, w * .04, countdownInk, .7),
                                SizedBox(height: w * .05),
                                _Line(w * .55, w * .11, countdownInk, 1),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      // The six prayers, from about halfway down, as on
                      // the tab.
                      for (var row = 0; row < 6; row++)
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            w * .12,
                            0,
                            w * .12,
                            w * .1,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _Line(w * .26, w * .035, timesInk, .85),
                              _Line(w * .18, w * .035, timesInk, .85),
                            ],
                          ),
                        ),
                      SizedBox(height: w * .1),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A rounded line standing in for a line of text.
class _Line extends StatelessWidget {
  const _Line(this.width, this.height, this.colour, this.opacity);

  final double width;
  final double height;
  final Color colour;
  final double opacity;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: colour.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(height / 2),
    ),
  );
}
