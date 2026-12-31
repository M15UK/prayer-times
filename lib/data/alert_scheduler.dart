import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';

import 'package:prayer_times/data/alert_payload.dart';
import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/dnd_plan.dart';
import 'package:prayer_times/data/place_times.dart';
import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';

/// Keeps the phone's waiting alerts and Do Not Disturb times in step with
/// the times on the screen: it plans them again whenever the times, the Asr
/// method, the language, the on/off choice or a choice on the Prayer alerts
/// page changes.
class AlertScheduler {
  AlertScheduler({
    required this.asr,
    required this.alerts,
    required this.clock,
    required this.settings,
    required this.replaceAll,
    required this.replaceDnd,
    this.now = DateTime.now,
  }) {
    asr.addListener(replan);
    alerts.addListener(replan);
    clock.addListener(replan);
    settings.changes.addListener(replan);
  }

  final ValueListenable<AsrMethod> asr;
  final ValueListenable<PrayerAlerts> alerts;

  /// 12- or 24-hour times in the alerts, or as the phone shows them.
  final ValueListenable<ClockFormat> clock;

  /// Each time's alert, reminders, Snooze, Do Not Disturb and full screen.
  final AlertSettings settings;

  /// Swaps every waiting alert on the phone for these.
  final Future<void> Function(List<PrayerAlert>, AlertDelivery) replaceAll;

  /// Swaps the phone's Do Not Disturb times for these (none: never).
  final Future<void> Function(List<DndWindow>) replaceDnd;
  final DateTime Function() now;

  ResolvedTimes? _times;
  AppLocalizations? _text;

  /// Each replacement waits for the one before, so the latest plan always
  /// lands last.
  Future<void> _queue = Future.value();

  /// The screen is showing new times.
  void timesLoaded(ResolvedTimes times) {
    _times = times;
    replan();
  }

  /// The screen's language may have changed. The same language again (the
  /// screen tells us often) changes nothing.
  void textChanged(AppLocalizations text) {
    if (text.localeName == _text?.localeName) return;
    _text = text;
    replan();
  }

  /// Plans the next [alertDays] days again from now. Also picks up a change
  /// to exact timing made in the phone's settings.
  void replan() {
    final (times, text) = (_times, _text);
    if (times == null || text == null) return;
    final choices = settings.current;
    final at = now();
    final planned = alerts.value == PrayerAlerts.off
        ? <PrayerAlert>[]
        : planAlerts(
            times: times,
            now: at,
            asr: asr.value,
            text: text,
            is24Hour: clock.value.resolve(phoneIs24Hour: _phoneIs24Hour),
            kinds: choices.kinds,
            reminders: choices.reminders,
          );
    final delivery = (
      snoozeMinutes: choices.snoozeMinutes,
      fullScreen: choices.fullScreen,
      labels: (
        stop: text.alertStop,
        snooze: text.alertSnooze,
        soundChannel: text.channelSound,
        silentChannel: text.channelSilent,
        reminderChannel: text.channelReminder,
      ),
    );
    // Do Not Disturb has its own switch, apart from the alerts.
    final dnd = choices.dnd
        ? planDnd(
            times.timetable,
            at,
            minutes: choices.dndMinutes,
            asr: asr.value,
          )
        : <DndWindow>[];
    _queue = _queue.then((_) => _replace(planned, delivery, dnd));
  }

  // Assumed until the screen reports the phone's own setting.
  bool _phoneIs24Hour = true;

  /// The phone's own 12/24-hour setting, for "as the phone". The same
  /// setting again (the screen tells us often) changes nothing.
  void phoneClockChanged(bool is24Hour) {
    if (is24Hour == _phoneIs24Hour) return;
    _phoneIs24Hour = is24Hour;
    replan();
  }

  Future<void> _replace(
    List<PrayerAlert> planned,
    AlertDelivery delivery,
    List<DndWindow> dnd,
  ) async {
    // Each tried on its own, so one failing can't stop the other. The next
    // change tries again; nothing else can be done here.
    try {
      await replaceAll(planned, delivery);
    } on Exception catch (error, stack) {
      log('Scheduling prayer alerts failed', error: error, stackTrace: stack);
    }
    try {
      await replaceDnd(dnd);
    } on Exception catch (error, stack) {
      log('Scheduling Do Not Disturb failed', error: error, stackTrace: stack);
    }
  }

  void dispose() {
    asr.removeListener(replan);
    alerts.removeListener(replan);
    clock.removeListener(replan);
    settings.changes.removeListener(replan);
  }
}
