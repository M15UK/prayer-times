import 'package:flutter/material.dart';

import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/widget_look_picker.dart';
import 'package:prayer_times/screens/widget_preview.dart';

/// The most of the page the widget itself takes, so its looks stay in reach.
const _stageShare = 0.44;

/// One widget's page: the widget as it will look, what it stands on, and
/// the button that adds it to the home screen. A choice saves at once, and
/// changes the widget where it is already on the home screen.
class WidgetEditor extends StatefulWidget {
  const WidgetEditor({
    super.key,
    required this.widget,
    required this.looks,
    required this.tools,
  });

  final HomeWidget widget;
  final ValueNotifier<WidgetLooks> looks;
  final WidgetTools tools;

  @override
  State<WidgetEditor> createState() => _WidgetEditorState();
}

class _WidgetEditorState extends State<WidgetEditor> {
  /// The look shown: the saved one, or a colour still being dragged.
  late WidgetLook _look = widget.looks.value[widget.widget] ?? lookPrayers;

  void _save(WidgetLook look) {
    setState(() => _look = look);
    widget.looks.value = {...widget.looks.value, widget.widget: look};
  }

  Future<void> _add() async {
    final messenger = ScaffoldMessenger.of(context);
    final byHand = AppLocalizations.of(context).addWidgetByHand;
    if (await widget.tools.add(widget.widget, _look)) return;
    messenger.showSnackBar(
      SnackBar(content: Text(byHand), duration: const Duration(seconds: 10)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: false, // see stale_keyboard_test.dart
      appBar: AppBar(title: Text(text.widgetName(widget.widget.name))),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, page) => Column(
            children: [
              _stage(page.maxHeight * _stageShare),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (widget.widget.hasLooks)
                      WidgetLookPicker(
                        look: _look,
                        onChosen: _save,
                        onDragged: (look) => setState(() => _look = look),
                      ),
                  ],
                ),
              ),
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
            look: _look,
            tools: widget.tools,
          ),
        ),
      ),
    ),
  );
}
