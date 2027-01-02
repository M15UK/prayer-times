import 'dart:convert';
import 'dart:developer' show log;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:prayer_times/data/widget_looks.dart';

/// The line to the Android widgets (WidgetCalls.kt listens on it).
const _channel = MethodChannel('com.mesharialsadoun.prayer_times/widgets');

/// One widget on the home or lock screen: Android's number for it, and its
/// choices.
typedef PlacedWidget = ({int id, HomeWidget widget, WidgetSetup setup});

/// What the phone does for the Widgets page: draws a widget, adds one, lists
/// those already placed, and changes one of them.
typedef WidgetTools = ({
  Future<Uint8List?> Function(HomeWidget widget, WidgetSetup setup) preview,
  Future<bool> Function(HomeWidget widget, WidgetSetup setup) add,
  Future<List<PlacedWidget>> Function() placed,
  Future<void> Function(int id, WidgetSetup setup) save,
});

const WidgetTools androidWidgetTools = (
  preview: previewAndroidWidget,
  add: addAndroidWidget,
  placed: placedAndroidWidgets,
  save: saveAndroidWidget,
);

/// Hands the widget payload to the Android widgets, which save it and redraw.
/// iOS has no widgets yet.
Future<void> publishToAndroidWidgets(String json) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  await _channel.invokeMethod<void>('publish', json);
}

/// [widget] with [setup] as Android draws it on the home screen (a PNG), or
/// null while there is nothing to draw: no times saved yet, or it failed.
Future<Uint8List?> previewAndroidWidget(HomeWidget widget, WidgetSetup setup) =>
    _ask('preview', {'widget': widget.id, 'setup': jsonEncode(setup)});

/// Opens the phone's own question for adding [widget] to the home screen.
/// False if this phone's home screen can't be asked.
Future<bool> addAndroidWidget(HomeWidget widget, WidgetSetup setup) async =>
    await _ask('add', {'widget': widget.id, 'setup': jsonEncode(setup)}) ??
    false;

/// Every widget on the home and lock screens.
Future<List<PlacedWidget>> placedAndroidWidgets() async {
  final placed = await _ask<List<Object?>>('placed') ?? const [];
  return [
    for (final copy in placed)
      if (copy case {
        'id': final int id,
        'widget': final String name,
        'setup': final String setup,
      })
        for (final widget in HomeWidget.values)
          if (widget.id == name)
            (id: id, widget: widget, setup: readSetup(setup, widget)),
  ];
}

/// Changes the placed widget [id].
Future<void> saveAndroidWidget(int id, WidgetSetup setup) =>
    _ask<void>('save', {'id': id, 'setup': jsonEncode(setup)});

/// Android's answer, or null when it failed.
Future<T?> _ask<T>(String method, [Map<String, Object>? arguments]) async {
  try {
    return await _channel.invokeMethod<T>(method, arguments);
  } on PlatformException catch (error, stack) {
    log('The widgets\' $method failed', error: error, stackTrace: stack);
    return null;
  }
}
