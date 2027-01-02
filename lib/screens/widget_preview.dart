import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/data/widget_looks.dart';

/// The corner of most widgets (WidgetPen.kt).
const widgetCorner = 28.0;

/// A stand-in for the phone's own wallpaper (its lightest colour is
/// PREVIEW_WALL in WidgetArtViews.kt), so glass and clear widgets look
/// here as they will on the home screen.
BoxDecoration homeScreenWall(Brightness brightness) => BoxDecoration(
  gradient: LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: brightness == Brightness.dark
        ? const [Color(0xFF3B424C), Color(0xFF23272E)]
        : const [Color(0xFF7FA3B5), Color(0xFF8D83A3), Color(0xFFB08E95)],
  ),
);

/// [widget] with [setup], drawn by the phone as it will be on the home
/// screen. While a new setup is drawn, the last one stays.
class WidgetPreview extends StatefulWidget {
  const WidgetPreview({
    super.key,
    required this.widget,
    required this.setup,
    required this.tools,
  });

  final HomeWidget widget;
  final WidgetSetup setup;
  final WidgetTools tools;

  @override
  State<WidgetPreview> createState() => _WidgetPreviewState();
}

class _WidgetPreviewState extends State<WidgetPreview> {
  Uint8List? _picture;
  var _drawing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_draw());
  }

  @override
  void didUpdateWidget(WidgetPreview old) {
    super.didUpdateWidget(old);
    if (old.setup != widget.setup) unawaited(_draw());
  }

  /// Draws the setup wanted now. One at a time: a colour being dragged asks
  /// for many, and only the newest one is worth drawing next.
  Future<void> _draw() async {
    if (_drawing) return;
    _drawing = true;
    var setup = widget.setup;
    while (true) {
      final picture = await widget.tools.preview(widget.widget, setup);
      if (!mounted) return;
      if (picture != null) setState(() => _picture = picture);
      if (setup == widget.setup) break;
      setup = widget.setup;
    }
    _drawing = false;
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: widget.widget.width / widget.widget.height,
    child: switch (_picture) {
      final picture? => Image.memory(
        picture,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
      null => DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(widgetCorner),
        ),
      ),
    },
  );
}
