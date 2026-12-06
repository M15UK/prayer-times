import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:prayer_times/data/alert_payload.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/prayer_alerts.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  const labels = (
    stop: 'Stop',
    snooze: 'Snooze',
    soundChannel: 'Prayer alerts',
    silentChannel: 'Silent prayer alerts',
    reminderChannel: 'Prayer reminders',
  );
  const asr = (
    kind: AlertKind.sound,
    title: 'Asr',
    body: '14:17 · London',
    time: '14:17',
    detail: 'London',
    snoozeMinutes: 10,
    overLockScreen: true,
    labels: labels,
  );

  test('comes back exactly as it went into the notification', () {
    expect(decodePayload(encodePayload(asr)), asr);
  });

  test('is ignored when missing, broken or not ours', () {
    expect(decodePayload(null), isNull);
    expect(decodePayload('{'), isNull);
    expect(decodePayload('{"title": "Asr"}'), isNull);
    expect(decodePayload('[1, 2]'), isNull);
  });

  group('Snooze', () {
    final now = DateTime.utc(2026, 10, 25, 14, 18);
    const asrId = 2026102503; // Asr on 25 October

    test('brings the same alert back after the chosen minutes', () {
      final snoozed = snoozedAlert(asr, id: asrId, now: now);

      expect(snoozed.at.toUtc(), DateTime.utc(2026, 10, 25, 14, 28));
      expect(snoozed.title, 'Asr');
      expect(snoozed.body, '14:17 · London');
      expect(snoozed.time, '14:17');
      expect(snoozed.detail, 'London');
      expect(snoozed.kind, AlertKind.sound);
      expect(snoozed.reminder, isFalse);
    });

    test('uses an id that replanning leaves alone, and keeps it if snoozed '
        'again', () {
      final once = snoozedAlert(asr, id: asrId, now: now);
      final twice = snoozedAlert(asr, id: once.id, now: now);

      expect(isSnoozeId(once.id), isTrue);
      expect(isSnoozeId(asrId), isFalse);
      expect(twice.id, once.id);
    });
  });
}
