/// The widgets: what each stands on and shows and how large its words are, as
/// chosen in the widget editor (Settings, Widgets).
library;

import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show immutable, setEquals;

import 'package:prayer_times/data/app_colour.dart';

/// Something a widget shows that can be switched off.
/// Never rename these: the Android side knows them by name.
enum WidgetPart { timer, line, time, times, date, place }

/// Every widget, with the size (dp) its preview is drawn at, the
/// parts that can be switched off, and those it shows at first. All of it is
/// the same in DrawnWidgets.kt. Never rename these: they name what is saved.
enum HomeWidget {
  // Glass, with a timer as the largest thing on them.
  glassSmall(82, 82, look: _startGlass),
  glassWide(179, 82, look: _startGlass),
  glass(
    179,
    179,
    look: _startGlass,
    offered: {WidgetPart.line, WidgetPart.time, WidgetPart.date},
    hidden: {WidgetPart.date},
  ),
  glassDay(
    372,
    179,
    look: _startGlass,
    offered: {
      WidgetPart.line,
      WidgetPart.times,
      WidgetPart.date,
      WidgetPart.place,
    },
    hidden: {WidgetPart.line},
  ),

  // On the app's own paintings.
  day(
    356,
    208,
    offered: {
      WidgetPart.timer,
      WidgetPart.line,
      WidgetPart.times,
      WidgetPart.date,
      WidgetPart.place,
    },
    hidden: {WidgetPart.place},
  ),
  sun(356, 184),
  strip(356, 84),
  slim(
    356,
    76,
    offered: {WidgetPart.timer, WidgetPart.date, WidgetPart.place},
    hidden: {WidgetPart.place},
  ),
  next(170, 170, offered: {WidgetPart.timer, WidgetPart.time}),
  ring(170, 170, offered: {WidgetPart.timer, WidgetPart.time}),
  hijriDay(170, 170, offered: {WidgetPart.date}),
  ramadan(170, 170),
  list(
    170,
    356,
    offered: {WidgetPart.timer, WidgetPart.date, WidgetPart.place},
  ),
  hijriMonth(356, 330, offered: {WidgetPart.time}),

  // On Samsung's lock screen, which the user adds there.
  lockSmall(61, 61, onLockScreen: true),
  lockWide(137, 61, onLockScreen: true),

  // The first six, on their own teal card.
  mini(170, 84, firstId: 'MiniWidget'),
  dateLocation(356, 84, firstId: 'DateLocationWidget'),
  prayerStrip(356, 84, firstId: 'PrayerStripWidget'),
  fullHorizontal(356, 184, firstId: 'FullHorizontalWidget'),
  digitalClock(263, 184, firstId: 'DigitalClockWidget'),
  fullVertical(263, 270, firstId: 'FullVerticalWidget');

  const HomeWidget(
    this.width,
    this.height, {
    this.look = lookPrayers,
    this.offered = const {},
    this.hidden = const {},
    this.firstId,
    this.onLockScreen = false,
  });

  final double width;
  final double height;

  /// What it stands on until the user chooses.
  final WidgetLook look;

  /// The parts that can be switched on and off, and those that start off.
  final Set<WidgetPart> offered;
  final Set<WidgetPart> hidden;

  /// How Android knows one of the first six.
  final String? firstId;

  final bool onLockScreen;

  String get id => firstId ?? name;

  /// Whether the user can choose what it stands on.
  bool get hasLooks => firstId == null && !onLockScreen;

  Set<WidgetPart> get shown => offered.difference(hidden);

  /// How it starts.
  WidgetSetup get setup => WidgetSetup(look, shown);
}

/// A look, as it is saved and sent to the widgets (WidgetLook.kt reads the
/// same words): [lookPrayers], a painting's name ([AppColour]), [lookGlass],
/// [lookWhite], [lookClear], glass over the wallpaper as "liquid" and its
/// level (0 to 100), or the user's own colour as "#RRGGBB".
typedef WidgetLook = String;

/// The painting of the next prayer's time of day.
const WidgetLook lookPrayers = 'prayers';
const WidgetLook lookGlass = 'glass';
const WidgetLook lookWhite = 'white';
const WidgetLook lookClear = 'clear';

/// How clear glass is at first: enough to see the wallpaper, and still a card.
const startLevel = 15;
const WidgetLook _startGlass = 'liquid$startLevel';

/// Glass over the wallpaper, from clear (0) to white (100).
WidgetLook lookOfLevel(int level) => 'liquid$level';

/// How white the glass of [look] is, or null if it isn't glass.
int? levelOfLook(WidgetLook look) {
  final level = _liquid.firstMatch(look)?.group(1);
  return level == null ? null : int.parse(level);
}

final _liquid = RegExp(r'^liquid(\d{1,2}|100)$');

/// A plain card in [colour].
WidgetLook lookOfColour(Color colour) =>
    '#${(colour.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// The user's own colour in [look], or null if it isn't one.
Color? colourOfLook(WidgetLook look) => _ownColour.hasMatch(look)
    ? Color(0xFF000000 | int.parse(look.substring(1), radix: 16))
    : null;

final _ownColour = RegExp(r'^#[0-9A-F]{6}$');

/// How large a widget's words are, in hundredths of the design's own size. That
/// fills its card, so they can only be smaller; for larger words the widget
/// itself is made larger. The same is in WidgetSetup.kt.
const ownSize = 100;
const smallestSize = 70;
const largestSize = ownSize;

/// What one widget stands on, the parts it shows, and how large its words are.
@immutable
class WidgetSetup {
  const WidgetSetup(this.look, this.parts, {this.size = ownSize});

  /// The setup in [saved], for a [widget]; anything missing or unknown is as
  /// the widget starts. Before version 1.3 only a look was saved, as text.
  factory WidgetSetup.read(Object? saved, HomeWidget widget) {
    final choices = switch (saved) {
      final String look => {'look': look},
      final Map<String, Object?> choices => choices,
      _ => const <String, Object?>{},
    };
    return WidgetSetup(
      switch (choices['look']) {
        final String look when _isLook(look) => look,
        _ => widget.look,
      },
      switch (choices['parts']) {
        final List<Object?> parts => {
          for (final part in widget.offered)
            if (parts.contains(part.name)) part,
        },
        _ => widget.shown,
      },
      size: switch (choices['size']) {
        final int size => size.clamp(smallestSize, largestSize),
        _ => ownSize,
      },
    );
  }

  final WidgetLook look;
  final Set<WidgetPart> parts;
  final int size;

  WidgetSetup withLook(WidgetLook look) => WidgetSetup(look, parts, size: size);

  WidgetSetup withPart(WidgetPart part, {required bool shown}) => WidgetSetup(
    look,
    shown ? {...parts, part} : parts.difference({part}),
    size: size,
  );

  WidgetSetup withSize(int size) => WidgetSetup(look, parts, size: size);

  /// As it is saved, and sent to Android (WidgetSetup.kt).
  Map<String, Object> toJson() => {
    'look': look,
    'parts': [
      for (final part in WidgetPart.values)
        if (parts.contains(part)) part.name,
    ],
    'size': size,
  };

  @override
  bool operator ==(Object other) =>
      other is WidgetSetup &&
      other.look == look &&
      other.size == size &&
      setEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(look, size, Object.hashAllUnordered(parts));
}

/// The one setup Android keeps as [saved] text for a placed [widget].
WidgetSetup readSetup(String saved, HomeWidget widget) =>
    WidgetSetup.read(saved.isEmpty ? null : jsonDecode(saved), widget);

/// What was chosen for each kind of widget, which the next one of it to be
/// added starts with. One left out is as it starts.
typedef WidgetSetups = Map<HomeWidget, WidgetSetup>;

String writeSetups(WidgetSetups setups) => jsonEncode({
  for (final MapEntry(:key, :value) in setups.entries) key.name: value,
});

/// The setups saved as [saved]. A widget this version doesn't know is left
/// out; throws a [FormatException] if it isn't a list of widgets at all.
WidgetSetups readSetups(String saved) {
  final setups = jsonDecode(saved);
  if (setups is! Map<String, Object?>) {
    throw FormatException('Not the widgets\' setups', saved);
  }
  return {
    for (final widget in HomeWidget.values)
      if (setups[widget.name] case final setup?)
        widget: WidgetSetup.read(setup, widget),
  };
}

bool _isLook(String look) =>
    const {lookPrayers, lookGlass, lookWhite, lookClear}.contains(look) ||
    AppColour.values.asNameMap().containsKey(look) ||
    levelOfLook(look) != null ||
    _ownColour.hasMatch(look);
