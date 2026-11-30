import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prayer_times/data/saved_value.dart';
import 'package:prayer_times/data/timetable.dart';

/// What a time's alert does. Saved by name, so never rename these. An adhan
/// joins them once there is a recording the app may use.
enum AlertKind { sound, silent, off }

/// The reminder lengths offered, in minutes before the prayer.
const reminderChoices = [5, 10, 15, 20, 30, 45];

/// The Snooze lengths offered, in minutes.
const snoozeChoices = [5, 10, 15, 20];

/// How long Do Not Disturb can stay on after a prayer starts, in minutes.
const dndChoices = [10, 15, 20, 30, 45];

/// Everything on the Prayer alerts page (besides the on/off switch), as one
/// value.
typedef AlertChoices = ({
  /// Only the times the user changed; [alertKindOf] gives the rest.
  Map<Prayer, AlertKind> kinds,

  /// Minutes before each time to remind (none: no reminder).
  Map<Prayer, int> reminders,
  int snoozeMinutes,
  bool dnd,
  int dndMinutes,
  bool fullScreen,
});

/// [prayer]'s alert: as chosen, else a sound for the five prayers and none
/// at sunrise.
AlertKind alertKindOf(Map<Prayer, AlertKind> kinds, Prayer prayer) =>
    kinds[prayer] ??
    (prayer == Prayer.sunrise ? AlertKind.off : AlertKind.sound);

/// The Prayer alerts page's choices, each listened to on its own.
class AlertSettings {
  /// Unsaved choices that start at the defaults (for tests).
  AlertSettings({
    ValueNotifier<Map<Prayer, AlertKind>>? kinds,
    ValueNotifier<Map<Prayer, int>>? reminders,
    ValueNotifier<int>? snoozeMinutes,
    ValueNotifier<bool>? dnd,
    ValueNotifier<int>? dndMinutes,
    ValueNotifier<bool>? fullScreen,
  }) : kinds = kinds ?? ValueNotifier(const {}),
       reminders = reminders ?? ValueNotifier(const {}),
       snoozeMinutes = snoozeMinutes ?? ValueNotifier(_defaultSnooze),
       dnd = dnd ?? ValueNotifier(false),
       dndMinutes = dndMinutes ?? ValueNotifier(_defaultDnd),
       fullScreen = fullScreen ?? ValueNotifier(false);

  /// The choices saved on the phone. Never rename these keys.
  factory AlertSettings.saved(SharedPreferences storage) => AlertSettings(
    kinds: SavedValue(
      storage,
      key: 'alertKinds',
      read: (saved) => _readMap(saved, _readKind),
      write: (kinds) => _writeMap(kinds, (kind) => kind.name),
      fallback: const {},
    ),
    reminders: SavedValue(
      storage,
      key: 'alertReminders',
      read: (saved) =>
          _readMap(saved, (value) => _offered(value, reminderChoices)),
      write: (reminders) => _writeMap(reminders, (minutes) => minutes),
      fallback: const {},
    ),
    snoozeMinutes: SavedValue(
      storage,
      key: 'snoozeMinutes',
      read: (saved) => _offered(int.parse(saved), snoozeChoices),
      write: (minutes) => '$minutes',
      fallback: _defaultSnooze,
    ),
    dnd: SavedValue(
      storage,
      key: 'dndOn',
      read: bool.parse,
      write: (on) => '$on',
      fallback: false,
    ),
    dndMinutes: SavedValue(
      storage,
      key: 'dndMinutes',
      read: (saved) => _offered(int.parse(saved), dndChoices),
      write: (minutes) => '$minutes',
      fallback: _defaultDnd,
    ),
    fullScreen: SavedValue(
      storage,
      key: 'fullScreenAlerts',
      read: bool.parse,
      write: (on) => '$on',
      fallback: false,
    ),
  );

  /// Set a new map to change these two: changing one in place would skip
  /// the save and the listeners.
  final ValueNotifier<Map<Prayer, AlertKind>> kinds;
  final ValueNotifier<Map<Prayer, int>> reminders;

  final ValueNotifier<int> snoozeMinutes;

  /// Do Not Disturb for [dndMinutes] after each prayer starts.
  final ValueNotifier<bool> dnd;
  final ValueNotifier<int> dndMinutes;

  /// Prayer alerts over the lock screen, where Android allows it.
  final ValueNotifier<bool> fullScreen;

  /// Fires when any choice changes, so the alerts can be planned again.
  late final Listenable changes = Listenable.merge([
    kinds,
    reminders,
    snoozeMinutes,
    dnd,
    dndMinutes,
    fullScreen,
  ]);

  /// The choices as they are now.
  AlertChoices get current => (
    kinds: kinds.value,
    reminders: reminders.value,
    snoozeMinutes: snoozeMinutes.value,
    dnd: dnd.value,
    dndMinutes: dndMinutes.value,
    fullScreen: fullScreen.value,
  );
}

const _defaultSnooze = 10;
const _defaultDnd = 20;

/// [value] if it is one of [choices]; anything else was not offered.
int _offered(Object? value, List<int> choices) =>
    value is int && choices.contains(value)
    ? value
    : throw FormatException('Not offered: $value');

AlertKind _readKind(Object? name) =>
    AlertKind.values.asNameMap()[name] ??
    (throw FormatException('Unknown alert kind "$name"'));

/// A saved {"fajr": …} map, skipping times this version doesn't know.
Map<Prayer, T> _readMap<T>(String saved, T Function(Object? value) read) {
  final json = jsonDecode(saved);
  if (json is! Map<String, dynamic>) {
    throw FormatException('Not a map of times: $saved');
  }
  final byName = Prayer.values.asNameMap();
  return Map.unmodifiable({
    for (final MapEntry(key: name, value: value) in json.entries)
      ?byName[name]: read(value),
  });
}

String _writeMap<T>(Map<Prayer, T> map, Object Function(T value) write) =>
    jsonEncode({
      for (final MapEntry(key: prayer, value: value) in map.entries)
        prayer.name: write(value),
    });
