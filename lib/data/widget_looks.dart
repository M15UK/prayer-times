/// The home-screen widgets and what each stands on, as chosen in the widget
/// editor (Settings, Widgets).
library;

import 'dart:convert';
import 'dart:ui' show Color;

import 'package:prayer_times/data/app_colour.dart';

/// Every home-screen widget, with the size (dp) its preview is drawn at.
/// Never rename these: they name the saved looks, and the Android side knows
/// each by [id].
enum HomeWidget {
  // Drawn by Android in the app's own look (DrawnWidgets.kt).
  day(356, 208),
  sun(356, 184),
  strip(356, 84),
  slim(356, 76),
  next(170, 170),
  ring(170, 170),
  hijriDay(170, 170),
  ramadan(170, 170),
  list(170, 356),
  hijriMonth(356, 330),

  // The first six, on their own teal card (WidgetStyles.kt).
  mini(170, 84, style: 'MiniWidget'),
  dateLocation(356, 84, style: 'DateLocationWidget'),
  prayerStrip(356, 100, style: 'PrayerStripWidget'),
  fullHorizontal(356, 184, style: 'FullHorizontalWidget'),
  digitalClock(263, 184, style: 'DigitalClockWidget'),
  fullVertical(263, 270, style: 'FullVerticalWidget');

  const HomeWidget(this.width, this.height, {this.style});

  final double width;
  final double height;

  /// The Android class of one of the first six.
  final String? style;

  String get id => style ?? name;

  /// Whether the user can choose what it stands on.
  bool get hasLooks => style == null;
}

/// A look, as it is saved and sent to the widgets (WidgetLook.kt reads the
/// same words): [lookPrayers], a painting's name ([AppColour]), [lookGlass],
/// [lookWhite], [lookClear], or the user's own colour as "#RRGGBB".
typedef WidgetLook = String;

/// The painting of the next prayer's time of day: how every widget starts.
const WidgetLook lookPrayers = 'prayers';
const WidgetLook lookGlass = 'glass';
const WidgetLook lookWhite = 'white';
const WidgetLook lookClear = 'clear';

/// A plain card in [colour].
WidgetLook lookOfColour(Color colour) =>
    '#${(colour.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// The user's own colour in [look], or null if it isn't one.
Color? colourOfLook(WidgetLook look) => _ownColour.hasMatch(look)
    ? Color(0xFF000000 | int.parse(look.substring(1), radix: 16))
    : null;

final _ownColour = RegExp(r'^#[0-9A-F]{6}$');

/// The looks chosen, by widget; one left out has [lookPrayers].
typedef WidgetLooks = Map<HomeWidget, WidgetLook>;

String writeLooks(WidgetLooks looks) => jsonEncode({
  for (final MapEntry(:key, :value) in looks.entries) key.name: value,
});

/// The looks saved as [saved]. A widget or look this version doesn't know is
/// left out; throws a [FormatException] if it isn't a list of looks at all.
WidgetLooks readLooks(String saved) {
  final looks = jsonDecode(saved);
  if (looks is! Map<String, Object?>) {
    throw FormatException('Not the widgets\' looks', saved);
  }
  return {
    for (final widget in HomeWidget.values)
      if (looks[widget.name] case final String look when _isLook(look))
        widget: look,
  };
}

bool _isLook(String look) =>
    const {lookPrayers, lookGlass, lookWhite, lookClear}.contains(look) ||
    AppColour.values.asNameMap().containsKey(look) ||
    _ownColour.hasMatch(look);
