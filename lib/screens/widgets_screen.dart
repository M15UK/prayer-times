import 'package:flutter/material.dart';

import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/widget_editor.dart';
import 'package:prayer_times/screens/widget_preview.dart';

/// The space between two widgets, as on a home screen.
const _gap = 16.0;

/// The widest widget: four columns of a home screen.
const _fullWidth = 356.0;

/// The Widgets page: every home-screen widget as it looks now, laid out as
/// on a home screen. A tap opens its editor.
class WidgetsScreen extends StatelessWidget {
  const WidgetsScreen({super.key, required this.looks, required this.tools});

  /// What each widget stands on.
  final ValueNotifier<WidgetLooks> looks;

  /// The phone's drawing and adding of widgets.
  final WidgetTools tools;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: false, // see stale_keyboard_test.dart
      appBar: AppBar(title: Text(text.widgets)),
      body: DecoratedBox(
        decoration: homeScreenWall(Theme.of(context).brightness),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            _gap,
            _gap,
            _gap,
            _gap + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: _fullWidth,
                  child: ValueListenableBuilder(
                    valueListenable: looks,
                    builder: (context, chosen, _) =>
                        Column(spacing: _gap, children: _rows(context, chosen)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _rows(BuildContext context, WidgetLooks chosen) {
    Widget tile(HomeWidget widget) => _Tile(
      widget: widget,
      look: chosen[widget] ?? lookPrayers,
      tools: tools,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              WidgetEditor(widget: widget, looks: looks, tools: tools),
        ),
      ),
    );
    Widget pair(HomeWidget one, HomeWidget two) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [tile(one), tile(two)],
    );
    return [
      tile(HomeWidget.day),
      pair(HomeWidget.next, HomeWidget.ring),
      tile(HomeWidget.strip),
      tile(HomeWidget.sun),
      tile(HomeWidget.slim),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          tile(HomeWidget.list),
          Column(
            spacing: _gap,
            children: [tile(HomeWidget.hijriDay), tile(HomeWidget.ramadan)],
          ),
        ],
      ),
      tile(HomeWidget.hijriMonth),
      for (final widget in HomeWidget.values)
        if (!widget.hasLooks) tile(widget),
    ];
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.widget,
    required this.look,
    required this.tools,
    required this.onTap,
  });

  final HomeWidget widget;
  final WidgetLook look;
  final WidgetTools tools;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: AppLocalizations.of(context).widgetName(widget.name),
    child: SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        children: [
          WidgetPreview(widget: widget, look: look, tools: tools),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(widgetCorner),
                onTap: onTap,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
