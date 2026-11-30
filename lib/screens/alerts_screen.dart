import 'dart:developer' show log;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/phone_notifications.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/prayer_name.dart';

/// The alert settings: each time's alert and reminder, the Snooze length,
/// Do Not Disturb at prayer, and full-screen alerts. Each choice saves at
/// once and the alerts are planned again.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({
    super.key,
    required this.settings,
    required this.notifications,
  });

  final AlertSettings settings;

  /// The phone, asked before Do Not Disturb or full screen switch on.
  final PhoneNotifications notifications;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.alertSettings)),
      body: ListView(
        children: [
          for (final prayer in Prayer.values)
            _TimeAlert(
              key: Key('alert-${prayer.name}'),
              prayer: prayer,
              settings: settings,
            ),
          const Divider(),
          _MinutesChoice(
            key: const Key('snooze'),
            title: text.snoozeFor,
            setting: settings.snoozeMinutes,
            choices: snoozeChoices,
          ),
          const Divider(),
          _AskingSwitch(
            title: text.dndAtPrayer,
            hint: text.dndHint,
            setting: settings.dnd,
            ask: () async =>
                await notifications.hasDndAccess() ||
                await notifications.askDndAccess(),
            refused: text.dndRefused,
          ),
          ValueListenableBuilder(
            valueListenable: settings.dnd,
            builder: (context, on, _) => _MinutesChoice(
              key: const Key('dndMinutes'),
              title: text.dndFor,
              setting: settings.dndMinutes,
              choices: dndChoices,
              enabled: on,
            ),
          ),
          const Divider(),
          _AskingSwitch(
            title: text.fullScreenAlert,
            hint: text.fullScreenHint,
            setting: settings.fullScreen,
            ask: notifications.askFullScreen,
            refused: text.fullScreenRefused,
          ),
        ],
      ),
    );
  }
}

/// One time's alert (sound, silent or off) and, unless off, its reminder.
class _TimeAlert extends StatelessWidget {
  const _TimeAlert({super.key, required this.prayer, required this.settings});

  final Prayer prayer;
  final AlertSettings settings;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([settings.kinds, settings.reminders]),
      builder: (context, _) {
        final kind = alertKindOf(settings.kinds.value, prayer);
        final reminders = settings.reminders.value;
        return ListTile(
          title: Text(prayerName(text, prayer)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              SegmentedButton<AlertKind>(
                segments: [
                  ButtonSegment(
                    value: AlertKind.sound,
                    label: Text(text.alertSound),
                  ),
                  ButtonSegment(
                    value: AlertKind.silent,
                    label: Text(text.alertSilent),
                  ),
                  ButtonSegment(
                    value: AlertKind.off,
                    label: Text(text.alertOff),
                  ),
                ],
                selected: {kind},
                showSelectedIcon: false,
                // A new map each time, which also saves it.
                onSelectionChanged: (chosen) =>
                    settings.kinds.value = Map.unmodifiable({
                      ...settings.kinds.value,
                      prayer: chosen.first,
                    }),
              ),
              if (kind != AlertKind.off)
                DropdownButton<int?>(
                  value: reminders[prayer],
                  items: [
                    DropdownMenuItem(child: Text(text.noReminder)),
                    for (final minutes in reminderChoices)
                      DropdownMenuItem(
                        value: minutes,
                        child: Text(text.minutesBefore(minutes)),
                      ),
                  ],
                  onChanged: (minutes) =>
                      settings.reminders.value = Map.unmodifiable({
                        for (final MapEntry(key: time, value: before)
                            in settings.reminders.value.entries)
                          if (time != prayer) time: before,
                        prayer: ?minutes,
                      }),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// A length in minutes, chosen from [choices].
class _MinutesChoice extends StatelessWidget {
  const _MinutesChoice({
    super.key,
    required this.title,
    required this.setting,
    required this.choices,
    this.enabled = true,
  });

  final String title;
  final ValueNotifier<int> setting;
  final List<int> choices;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ValueListenableBuilder(
      valueListenable: setting,
      builder: (context, minutes, _) => ListTile(
        enabled: enabled,
        title: Text(title),
        trailing: DropdownButton<int>(
          value: minutes,
          items: [
            for (final choice in choices)
              DropdownMenuItem(
                value: choice,
                child: Text(text.minutesValue('$choice')),
              ),
          ],
          onChanged: enabled
              ? (choice) {
                  if (choice != null) setting.value = choice;
                }
              : null,
        ),
      ),
    );
  }
}

/// A switch that asks the phone first before it turns on, and stays off,
/// saying [refused], if the phone says no.
class _AskingSwitch extends StatelessWidget {
  const _AskingSwitch({
    required this.title,
    required this.hint,
    required this.setting,
    required this.ask,
    required this.refused,
  });

  final String title;
  final String hint;
  final ValueNotifier<bool> setting;

  /// True if the phone allows it (asking the user if needed).
  final Future<bool> Function() ask;
  final String refused;

  Future<void> _turnOn(BuildContext context) async {
    try {
      final allowed = await ask();
      if (allowed) {
        setting.value = true;
      } else if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(refused)));
      }
    } on PlatformException catch (error, stack) {
      // E.g. another request is open. It stays off, so the next tap asks
      // again.
      log('Asking for $title failed', error: error, stackTrace: stack);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: setting,
    builder: (context, on, _) => SwitchListTile(
      title: Text(title),
      subtitle: Text(hint),
      value: on,
      onChanged: (turnOn) => turnOn ? _turnOn(context) : setting.value = false,
    ),
  );
}
