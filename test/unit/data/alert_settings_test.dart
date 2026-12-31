import 'package:flutter_test/flutter_test.dart';

import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/timetable.dart';

import 'saved_setting_test.dart' show storageWith;

void main() {
  test('starts with a sound for the five prayers, sunrise off, and no '
      'reminders, Do Not Disturb or full screen', () {
    final current = AlertSettings().current;

    for (final prayer in Prayer.values) {
      expect(
        alertKindOf(current.kinds, prayer),
        prayer == Prayer.sunrise ? AlertKind.off : AlertKind.sound,
        reason: '$prayer',
      );
    }
    expect(current.reminders, isEmpty);
    expect(current.snoozeMinutes, 10);
    expect(current.dnd, isFalse);
    expect(current.dndMinutes, 20);
    expect(current.fullScreen, isFalse);
  });

  test('saved choices start the same way', () async {
    final saved = AlertSettings.saved(await storageWith({})).current;

    expect(saved.snoozeMinutes, 10);
    expect(saved.kinds, isEmpty);
  });

  test('remembers every choice the next time the app starts', () async {
    final storage = await storageWith({});

    AlertSettings.saved(storage)
      ..kinds.value = {
        Prayer.fajr: AlertKind.silent,
        Prayer.sunrise: AlertKind.sound,
      }
      ..reminders.value = {Prayer.asr: 15}
      ..snoozeMinutes.value = 5
      ..dnd.value = true
      ..dndMinutes.value = 30
      ..fullScreen.value = true;
    final again = AlertSettings.saved(storage).current;

    expect(again.kinds, {
      Prayer.fajr: AlertKind.silent,
      Prayer.sunrise: AlertKind.sound,
    });
    expect(again.reminders, {Prayer.asr: 15});
    expect(again.snoozeMinutes, 5);
    expect(again.dnd, isTrue);
    expect(again.dndMinutes, 30);
    expect(again.fullScreen, isTrue);
  });

  test('ignores saved values that are broken or not offered', () async {
    final storage = await storageWith({
      'alertKinds': '{"fajr": "loud"}',
      'alertReminders': '{"asr": 7}',
      'snoozeMinutes': '3',
      'dndOn': 'perhaps',
      'dndMinutes': '90',
      'fullScreenAlerts': '{',
    });

    final current = AlertSettings.saved(storage).current;

    expect(current.kinds, isEmpty);
    expect(current.reminders, isEmpty);
    expect(current.snoozeMinutes, 10);
    expect(current.dnd, isFalse);
    expect(current.dndMinutes, 20);
    expect(current.fullScreen, isFalse);
  });

  test('tells listeners when any choice changes', () {
    final settings = AlertSettings();
    var heard = 0;
    settings.changes.addListener(() => heard++);

    settings.snoozeMinutes.value = 5;
    settings.reminders.value = {Prayer.isha: 10};

    expect(heard, 2);
  });
}
