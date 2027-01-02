import 'package:flutter/material.dart';

/// A slider over a bar of the [colours] it chooses between.
class BarSlider extends StatelessWidget {
  const BarSlider({
    super.key,
    required this.label,
    required this.value,
    required this.colours,
    required this.onChanged,
    required this.onChangeEnd,
    this.ends,
    this.showsLabel = true,
    this.divisions,
    this.spoken,
  });

  final String label;
  final double value;
  final List<Color> colours;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  /// What the slider's two ends are called, under it.
  final (String, String)? ends;

  /// Off where a heading above says the same.
  final bool showsLabel;

  /// How many steps it has, or null if it is smooth.
  final int? divisions;

  /// What a screen reader says for a value, if not its share of the whole.
  final String Function(double value)? spoken;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showsLabel)
          ExcludeSemantics(
            child: Text(label, style: Theme.of(context).textTheme.titleSmall),
          ),
        // A drag that starts at the screen's very edge is the phone's own
        // Back, so neither end of the slider is there.
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.systemGestureInsetsOf(context).left,
          ),
          child: _slider(context),
        ),
      ],
    );
  }

  Widget _slider(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outlineVariant;
    return Column(
      children: [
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
                  activeTickMarkColor: Colors.transparent,
                  inactiveTickMarkColor: Colors.transparent,
                  showValueIndicator: ShowValueIndicator.never,
                  thumbColor: Colors.white,
                  thumbShape: RoundSliderThumbShape(
                    enabledThumbRadius: 13,
                    elevation: 3,
                  ),
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
                child: Slider(
                  value: value,
                  divisions: divisions,
                  semanticFormatterCallback: spoken,
                  onChanged: onChanged,
                  onChangeEnd: onChangeEnd,
                ),
              ),
            ),
          ],
        ),
        if (ends case (final first, final last))
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 16,
              children: [
                for (final end in [first, last])
                  Flexible(
                    child: Text(
                      end,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
