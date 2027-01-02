import 'dart:async';

import 'package:flutter/material.dart';

import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/data/widget_looks.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/widget_editor.dart';
import 'package:prayer_times/screens/widget_preview.dart';

/// The space between two widgets, as on a home screen.
const _gap = 14.0;

/// The widest widget: four columns of a home screen.
const _fullWidth = 372.0;

/// The older widgets are designed for a slightly narrower home screen: here
/// they are as wide as the rest.
const _stretch = _fullWidth / 356;

/// The Widgets page: the widgets already placed, each with its own settings, and then every widget there is, laid out as on a home screen. A
/// tap opens its editor.
class WidgetsScreen extends StatefulWidget {
  const WidgetsScreen({super.key, required this.looks, required this.tools});

  /// What the next of each widget starts with.
  final ValueNotifier<WidgetSetups> looks;

  /// The phone's drawing, adding and changing of widgets.
  final WidgetTools tools;

  @override
  State<WidgetsScreen> createState() => _WidgetsScreenState();
}

class _WidgetsScreenState extends State<WidgetsScreen> {
  var _placed = const <PlacedWidget>[];

  /// One may have been added or removed while the app was away.
  late final _returns = AppLifecycleListener(onResume: _load);

  @override
  void initState() {
    super.initState();
    _returns;
    unawaited(_load());
  }

  @override
  void dispose() {
    _returns.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final placed = await widget.tools.placed();
    if (mounted) setState(() => _placed = placed);
  }

  void _open(WidgetEditor editor) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => editor))
          .ignore();

  void _openKind(HomeWidget kind) => _open(
    WidgetEditor(
      widget: kind,
      setup: widget.looks.value[kind] ?? kind.setup,
      onChanged: (setup) =>
          widget.looks.value = {...widget.looks.value, kind: setup},
      tools: widget.tools,
      canAdd: true,
    ),
  );

  void _openCopy(PlacedWidget copy) => _open(
    WidgetEditor(
      widget: copy.widget,
      setup: copy.setup,
      onChanged: (setup) => _change(copy.id, setup),
      tools: widget.tools,
    ),
  );

  void _change(int id, WidgetSetup setup) {
    setState(
      () => _placed = [
        for (final copy in _placed)
          copy.id == id ? (id: id, widget: copy.widget, setup: setup) : copy,
      ],
    );
    unawaited(widget.tools.save(id, setup));
  }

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
                    valueListenable: widget.looks,
                    builder: (context, chosen, _) => Column(
                      spacing: _gap,
                      children: [
                        ..._copies(text.widgetsPlaced, onLockScreen: false),
                        ..._copies(text.widgetsLocked, onLockScreen: true),
                        if (_placed.isNotEmpty) _Heading(text.widgetsToAdd),
                        ..._kinds(chosen),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The placed widgets on one of the two screens, under [heading].
  List<Widget> _copies(String heading, {required bool onLockScreen}) {
    final copies = [
      for (final copy in _placed)
        if (copy.widget.onLockScreen == onLockScreen) copy,
    ];
    if (copies.isEmpty) return const [];
    return [
      _Heading(heading),
      SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final copy in copies)
              _Tile(
                key: ValueKey(copy.id),
                widget: copy.widget,
                setup: copy.setup,
                tools: widget.tools,
                onTap: () => _openCopy(copy),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _kinds(WidgetSetups chosen) {
    Widget tile(HomeWidget kind) => SizedBox(
      width: kind.look == lookPrayers ? kind.width * _stretch : kind.width,
      child: FittedBox(
        child: _Tile(
          widget: kind,
          setup: chosen[kind] ?? kind.setup,
          tools: widget.tools,
          onTap: () => _openKind(kind),
        ),
      ),
    );
    Widget row(List<Widget> tiles) =>
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: tiles);
    Widget column(List<Widget> tiles) => Column(spacing: _gap, children: tiles);
    return [
      row([
        tile(HomeWidget.glass),
        column([tile(HomeWidget.glassWide), tile(HomeWidget.glassSmall)]),
      ]),
      tile(HomeWidget.glassDay),
      tile(HomeWidget.day),
      row([tile(HomeWidget.next), tile(HomeWidget.ring)]),
      tile(HomeWidget.strip),
      tile(HomeWidget.sun),
      tile(HomeWidget.slim),
      row([
        tile(HomeWidget.list),
        column([tile(HomeWidget.hijriDay), tile(HomeWidget.ramadan)]),
      ]),
      tile(HomeWidget.hijriMonth),
      for (final kind in HomeWidget.values)
        if (kind.firstId != null) tile(kind),
    ];
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
      child: SizedBox(
        width: double.infinity,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : const Color(0xFF14203A),
          ),
        ),
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.widget,
    required this.setup,
    required this.tools,
    required this.onTap,
  });

  final HomeWidget widget;
  final WidgetSetup setup;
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
          WidgetPreview(widget: widget, setup: setup, tools: tools),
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
