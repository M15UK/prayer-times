import 'package:flutter/material.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/app_theme.dart';
import 'package:prayer_times/screens/style_picker.dart';
import 'package:prayer_times/screens/widget_preview.dart';

const _gap = 12.0;
const _perRow = 3;
const _swatchHeight = 60.0;

/// The user's own colours all have this strength, so any of them sits well
/// beside the paintings; the two sliders choose the rest.
const _strength = 0.5;
const _darkest = 0.08;
const _lightest = 0.95;

/// The app's own blue, where a colour of one's own starts.
const _firstColour = Color(0xFF335F99);

/// What a widget stands on: the prayers' pictures, a painting, dark glass,
/// white, clear, or a colour of the user's own with its two sliders.
class WidgetLookPicker extends StatefulWidget {
  const WidgetLookPicker({
    super.key,
    required this.look,
    required this.onChosen,
    required this.onDragged,
  });

  final WidgetLook look;

  /// A look was chosen: save it.
  final ValueChanged<WidgetLook> onChosen;

  /// A colour is still being dragged: only show it.
  final ValueChanged<WidgetLook> onDragged;

  @override
  State<WidgetLookPicker> createState() => _WidgetLookPickerState();
}

class _WidgetLookPickerState extends State<WidgetLookPicker> {
  /// The user's own colour, kept while another look is tried. Its hue is
  /// kept apart from the colour, as near black and white it would be lost.
  late HSLColor _own = HSLColor.fromColor(
    colourOfLook(widget.look) ?? _firstColour,
  );

  WidgetLook _ownWith({double? hue, double? shade}) {
    setState(
      () => _own = HSLColor.fromAHSL(
        1,
        hue ?? _own.hue,
        _strength,
        shade ?? _own.lightness,
      ),
    );
    return lookOfColour(_own.toColor());
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final isOwn = colourOfLook(widget.look) != null;
    final own = _own.toColor();
    final options = <(WidgetLook, String, Widget)>[
      (lookPrayers, text.lookPrayers, const _DaySwatch()),
      for (final style in AppColour.values)
        (style.name, styleName(text, style), _PictureSwatch(style)),
      (
        lookGlass,
        text.lookGlass,
        const _CardSwatch(card: Color(0xB30E172D), ink: Colors.white),
      ),
      (
        lookWhite,
        text.lookWhite,
        const _CardSwatch(card: Colors.white, ink: Color(0xFF14203A)),
      ),
      (
        lookClear,
        text.lookClear,
        const _CardSwatch(card: Colors.transparent, ink: Colors.white),
      ),
      (
        isOwn ? widget.look : lookOfColour(own),
        text.lookOwn,
        ColoredBox(
          color: own,
          child: Icon(
            Icons.palette_outlined,
            color: own.computeLuminance() > 0.4 ? Colors.black87 : Colors.white,
          ),
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, space) {
        final width = (space.maxWidth - _gap * (_perRow - 1)) / _perRow;
        return Column(
          children: [
            Wrap(
              spacing: _gap,
              runSpacing: _gap,
              children: [
                for (final (look, name, swatch) in options)
                  PictureOption(
                    name: name,
                    chosen: look == widget.look,
                    width: width,
                    onTap: () => widget.onChosen(look),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: double.infinity,
                        height: _swatchHeight,
                        child: swatch,
                      ),
                    ),
                  ),
              ],
            ),
            if (isOwn) ...[
              const SizedBox(height: 16),
              _ColourSlider(
                label: text.lookColour,
                value: _own.hue / 360,
                colours: [
                  for (var hue = 0.0; hue <= 360; hue += 60)
                    HSLColor.fromAHSL(1, hue, _strength, 0.5).toColor(),
                ],
                onChanged: (at) => widget.onDragged(_ownWith(hue: at * 360)),
                onChangeEnd: (at) => widget.onChosen(_ownWith(hue: at * 360)),
              ),
              _ColourSlider(
                label: text.lookShade,
                value: ((_own.lightness - _darkest) / (_lightest - _darkest))
                    .clamp(0, 1),
                colours: [
                  for (final at in const [0.0, 0.5, 1.0])
                    HSLColor.fromAHSL(
                      1,
                      _own.hue,
                      _strength,
                      _shadeAt(at),
                    ).toColor(),
                ],
                onChanged: (at) =>
                    widget.onDragged(_ownWith(shade: _shadeAt(at))),
                onChangeEnd: (at) =>
                    widget.onChosen(_ownWith(shade: _shadeAt(at))),
              ),
            ],
          ],
        );
      },
    );
  }

  double _shadeAt(double at) => _darkest + (_lightest - _darkest) * at;
}

/// A slider over a bar of the [colours] it chooses between.
class _ColourSlider extends StatelessWidget {
  const _ColourSlider({
    required this.label,
    required this.value,
    required this.colours,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String label;
  final double value;
  final List<Color> colours;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outlineVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(label, style: Theme.of(context).textTheme.titleSmall),
        ),
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 16,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  // The slider runs with the language, so the bar must too.
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: colours,
                ),
                border: Border.all(color: outline),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            Semantics(
              label: label,
              child: SliderTheme(
                data: const SliderThemeData(
                  trackHeight: 16,
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  thumbColor: Colors.white,
                  thumbShape: RoundSliderThumbShape(
                    enabledThumbRadius: 13,
                    elevation: 3,
                  ),
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
                child: Slider(
                  value: value,
                  onChanged: onChanged,
                  onChangeEnd: onChangeEnd,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The valley at dawn, noon, sunset and night, side by side.
class _DaySwatch extends StatelessWidget {
  const _DaySwatch();

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final prayer in const ['fajr', 'dhuhr', 'maghrib', 'isha'])
        Expanded(
          child: _Painting('assets/backgrounds/alert_$prayer.jpg', at: 0.12),
        ),
    ],
  );
}

class _PictureSwatch extends StatelessWidget {
  const _PictureSwatch(this.style);

  final AppColour style;

  @override
  Widget build(BuildContext context) =>
      _Painting(stylePainting(style).asset, at: -0.08);
}

/// A painting cropped [at] its town or ridge.
class _Painting extends StatelessWidget {
  const _Painting(this.asset, {required this.at});

  final String asset;
  final double at;

  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    fit: BoxFit.cover,
    alignment: Alignment(0, at),
    // Small on screen, so never kept at its full size.
    cacheWidth: (120 * MediaQuery.devicePixelRatioOf(context)).ceil(),
    excludeFromSemantics: true,
  );
}

/// A small plain card with two lines of words, on the wallpaper.
class _CardSwatch extends StatelessWidget {
  const _CardSwatch({required this.card, required this.ink});

  final Color card;
  final Color ink;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: homeScreenWall(Theme.of(context).brightness),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [_line(34, 6), _line(22, 4)],
          ),
        ),
      ),
    ),
  );

  Widget _line(double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: ink,
      borderRadius: BorderRadius.circular(height / 2),
    ),
  );
}
