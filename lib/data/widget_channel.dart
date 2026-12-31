import 'dart:developer' show log;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:prayer_times/data/widget_looks.dart';

/// The line to the Android widgets (MainActivity.kt listens on it).
const _channel = MethodChannel('com.mesharialsadoun.prayer_times/widgets');

/// What the phone does for the Widgets page: draws a widget, and adds one.
typedef WidgetTools = ({
  Future<Uint8List?> Function(HomeWidget widget, WidgetLook look) preview,
  Future<bool> Function(HomeWidget widget, WidgetLook look) add,
});

const WidgetTools androidWidgetTools = (
  preview: previewAndroidWidget,
  add: addAndroidWidget,
);

/// Hands the widget payload to the Android widgets, which save it and redraw.
/// iOS has no widgets yet.
Future<void> publishToAndroidWidgets(String json) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  await _channel.invokeMethod<void>('publish', json);
}

/// [widget] on [look] as Android draws it on the home screen (a PNG), or
/// null while there is nothing to draw: no times saved yet, or it failed.
Future<Uint8List?> previewAndroidWidget(
  HomeWidget widget,
  WidgetLook look,
) async {
  try {
    return await _channel.invokeMethod<Uint8List>('preview', {
      'widget': widget.id,
      'look': look,
      'width': widget.width,
      'height': widget.height,
    });
  } on PlatformException catch (error, stack) {
    log('Drawing a widget failed', error: error, stackTrace: stack);
    return null;
  }
}

/// Opens the phone's own question for adding [widget] to the home screen.
/// False if this phone's home screen can't be asked.
Future<bool> addAndroidWidget(HomeWidget widget, WidgetLook look) async {
  try {
    return await _channel.invokeMethod<bool>('add', {
          'widget': widget.id,
          'look': look,
        }) ??
        false;
  } on PlatformException catch (error, stack) {
    log('Adding a widget failed', error: error, stackTrace: stack);
    return false;
  }
}
