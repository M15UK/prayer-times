import 'package:flutter/material.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/choice_section.dart';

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
};

/// The Style choice: a small preview of the Times tab in each style, with
/// its name underneath, saved into [setting] the moment one is tapped.
class StylePicker extends StatelessWidget {
  const StylePicker({super.key, required this.setting});

  final ValueNotifier<AppColour> setting;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ValueListenableBuilder(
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
                  AppColour.values.length,
                );
                final width = (space.maxWidth - _gap * (perRow - 1)) / perRow;
                return Wrap(
                  spacing: _gap,
                  runSpacing: _gap,
                  children: [
                    for (final style in AppColour.values)
                      PictureOption(
                        name: styleName(text, style),
                        chosen: style == chosen,
                        width: width,
                        onTap: () => setting.value = style,
                        child: StylePreview(style: style),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// One of several looks: its picture, ringed when chosen, and its name.
class PictureOption extends StatelessWidget {
  const PictureOption({
    super.key,
    required this.name,
    required this.chosen,
    required this.width,
    required this.onTap,
    required this.child,
  });

  final String name;
  final bool chosen;
  final double width;
  final VoidCallback onTap;

  /// The picture, its corners 14 round.
  final Widget child;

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
                          child: child,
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

/// A small Times tab in [style]: its painting, the countdown at the top and
/// the times below, drawn as white lines.
class StylePreview extends StatelessWidget {
  const StylePreview({super.key, required this.style});

  final AppColour style;

  @override
  Widget build(BuildContext context) {
    final picture = stylePainting(style);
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
                  ColoredBox(color: picture.ground),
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
                      Padding(
                        padding: EdgeInsets.fromLTRB(0, w * .14, 0, w * .1),
                        child: Center(
                          child: Column(
                            children: [
                              _Line(w * .3, w * .04, .7),
                              SizedBox(height: w * .05),
                              _Line(w * .55, w * .11, 1),
                            ],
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
                              _Line(w * .26, w * .035, .85),
                              _Line(w * .18, w * .035, .85),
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

/// A rounded white line standing in for a line of text.
class _Line extends StatelessWidget {
  const _Line(this.width, this.height, this.opacity);

  final double width;
  final double height;
  final double opacity;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(height / 2),
    ),
  );
}
