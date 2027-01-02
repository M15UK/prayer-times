import 'package:flutter/material.dart';

import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/bar_slider.dart';
import 'package:prayer_times/screens/choice_section.dart';
import 'package:prayer_times/screens/widget_look_picker.dart';
import 'package:prayer_times/screens/widget_preview.dart';

/// The most of the page the widget itself takes, so its choices stay in reach.
const _stageShare = 0.44;

/// The text size moves this much at a time.
const _sizeStep = 5;

/// One widget's page: the widget as it will look, how large its words are, what
/// it shows, and what it stands on. A choice saves at once. For a widget still
/// to be added there is also the button that adds it.
class WidgetEditor extends StatefulWidget {
  const WidgetEditor({
    super.key,
    required this.widget,
    required this.setup,
    required this.onChanged,
    required this.tools,
    this.canAdd = false,
    this.onClose,
  });

  final HomeWidget widget;

  /// How it is set up when the page opens.
  final WidgetSetup setup;
  final ValueChanged<WidgetSetup> onChanged;
  final WidgetTools tools;
  final bool canAdd;

  /// Leaves the page when it is not on top of another one.
  final VoidCallback? onClose;

  @override
  State<WidgetEditor> createState() => _WidgetEditorState();
}

class _WidgetEditorState extends State<WidgetEditor> {
  /// The setup shown: the saved one, or one still being dragged.
  late WidgetSetup _setup = widget.setup;

  void _show(WidgetSetup setup) => setState(() => _setup = setup);

  void _save(WidgetSetup setup) {
    _show(setup);
    widget.onChanged(setup);
  }

  Future<void> _add() async {
    final messenger = ScaffoldMessenger.of(context);
    final byHand = AppLocalizations.of(context).addWidgetByHand;
    if (await widget.tools.add(widget.widget, _setup)) return;
    messenger.showSnackBar(
      SnackBar(content: Text(byHand), duration: const Duration(seconds: 10)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: false, // see stale_keyboard_test.dart
      appBar: AppBar(
        leading: switch (widget.onClose) {
          final close? => BackButton(onPressed: close),
          null => null,
        },
        title: Text(text.widgetName(widget.widget.name)),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, page) => Column(
            children: [
              _stage(page.maxHeight * _stageShare),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    SectionHeading(text.widgetTextSize),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: _sizeSlider(text),
                    ),
                    if (widget.widget.offered.isNotEmpty) ...[
                      SectionHeading(text.widgetShows),
                      for (final part in WidgetPart.values)
                        if (widget.widget.offered.contains(part))
                          SwitchListTile(
                            title: Text(_partName(text, part)),
                            value: _setup.parts.contains(part),
                            onChanged: (on) =>
                                _save(_setup.withPart(part, shown: on)),
                          ),
                    ],
                    if (widget.widget.hasLooks) ...[
                      SectionHeading(text.widgetLook),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: WidgetLookPicker(
                          look: _setup.look,
                          onChosen: (look) => _save(_setup.withLook(look)),
                          onDragged: (look) => _show(_setup.withLook(look)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.canAdd)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _add,
                    icon: const Icon(Icons.add),
                    label: Text(
                      text.addToHomeScreen,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sizeSlider(AppLocalizations text) {
    final grey = Theme.of(context).colorScheme.surfaceContainerHighest;
    int sizeAt(double at) =>
        (smallestSize + at * (largestSize - smallestSize)).round();
    return BarSlider(
      label: text.widgetTextSize,
      showsLabel: false,
      value: (_setup.size - smallestSize) / (largestSize - smallestSize),
      divisions: (largestSize - smallestSize) ~/ _sizeStep,
      colours: [grey, grey],
      ends: (text.textSmaller, text.textLarger),
      spoken: (at) => '${sizeAt(at)}%',
      onChanged: (at) => _show(_setup.withSize(sizeAt(at))),
      onChangeEnd: (at) => _save(_setup.withSize(sizeAt(at))),
    );
  }

  Widget _stage(double height) => Container(
    width: double.infinity,
    height: height,
    padding: const EdgeInsets.all(16),
    decoration: homeScreenWall(Theme.of(context).brightness),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: widget.widget.width,
        child: Semantics(
          image: true,
          label: AppLocalizations.of(context).widgetName(widget.widget.name),
          child: WidgetPreview(
            widget: widget.widget,
            setup: _setup,
            tools: widget.tools,
          ),
        ),
      ),
    ),
  );
}

String _partName(AppLocalizations text, WidgetPart part) => switch (part) {
  WidgetPart.timer => text.widgetPartTimer,
  WidgetPart.line => text.widgetPartLine,
  WidgetPart.time => text.widgetPartTime,
  WidgetPart.times => text.widgetPartTimes,
  WidgetPart.date => text.widgetPartDate,
  WidgetPart.place => text.widgetPartPlace,
};
