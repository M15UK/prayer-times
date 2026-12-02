import 'dart:developer' show log;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:prayer_times/data/alert_settings.dart';
import 'package:prayer_times/data/phone_notifications.dart';
import 'package:prayer_times/data/prayer_alerts.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/alert_permission.dart';

/// The Alerts tab: the switch for all prayer alerts, one card per time
/// (tap it to choose its alert and reminder), then the Snooze length, Do
/// Not Disturb at prayer and full-screen alerts. Each choice saves at once
/// and the alerts are planned again.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({
    super.key,
    required this.settings,
    required this.alerts,
    required this.notifications,
    this.times = const {},
    this.is24Hour = true,
  });

  final AlertSettings settings;

  /// All prayer alerts on or off.
  final ValueNotifier<PrayerAlerts> alerts;

  /// The phone, asked before alerts, Do Not Disturb or full screen switch on.
  final PhoneNotifications notifications;

  /// Today's start times ("HH:mm"), shown on the cards (empty until loaded).
  final Map<Prayer, String> times;
  final bool is24Hour;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ValueListenableBuilder(
            valueListenable: alerts,
            builder: (context, choice, _) => SwitchListTile(
              title: Text(text.prayerAlerts),
              subtitle: Text(text.prayerAlertsHint),
              // Not yet asked counts as on.
              value: choice != PrayerAlerts.off,
              onChanged: (on) => on
                  ? turnOnAlerts(
                      context,
                      notifications: notifications,
                      alerts: alerts,
                    )
                  : alerts.value = PrayerAlerts.off,
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final prayer in Prayer.values)
          _TimeCard(
            key: Key('alert-${prayer.name}'),
            prayer: prayer,
            time: switch (times[prayer]) {
              final time? => formatClock(time, is24Hour: is24Hour, text: text),
              null => null,
            },
            settings: settings,
          ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              _MinutesChoice(
                key: const Key('snooze'),
                title: text.snoozeFor,
                setting: settings.snoozeMinutes,
                choices: snoozeChoices,
              ),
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
              _AskingSwitch(
                title: text.fullScreenAlert,
                hint: text.fullScreenHint,
                setting: settings.fullScreen,
                ask: notifications.askFullScreen,
                refused: text.fullScreenRefused,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One time's card: its name and today's time, its reminder, and a bell
/// showing Sound, Silent or Off. Tap it to change them.
class _TimeCard extends StatelessWidget {
  const _TimeCard({
    super.key,
    required this.prayer,
    required this.time,
    required this.settings,
  });

  final Prayer prayer;
  final String? time;
  final AlertSettings settings;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([settings.kinds, settings.reminders]),
      builder: (context, _) {
        final kind = alertKindOf(settings.kinds.value, prayer);
        final reminder = settings.reminders.value[prayer];
        final off = kind == AlertKind.off;
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 8,
            ),
            title: Text(
              prayerName(text, prayer),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            subtitle: Text(
              [
                ?time,
                if (!off && reminder != null) text.minutesBefore(reminder),
              ].join(text.listSeparator),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_kindName(text, kind)),
                const SizedBox(width: 8),
                Icon(switch (kind) {
                  AlertKind.sound => Icons.notifications_active,
                  AlertKind.silent => Icons.notifications_paused_outlined,
                  AlertKind.off => Icons.notifications_off_outlined,
                }),
                const Icon(Icons.chevron_right),
              ],
            ),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              builder: (_) =>
                  _TimeAlertSheet(prayer: prayer, settings: settings),
            ),
          ),
        );
      },
    );
  }
}

/// The sheet behind a time's card: its alert (sound, silent or off) and,
/// unless off, its reminder.
class _TimeAlertSheet extends StatelessWidget {
  const _TimeAlertSheet({required this.prayer, required this.settings});

  final Prayer prayer;
  final AlertSettings settings;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([settings.kinds, settings.reminders]),
      builder: (context, _) {
        final kind = alertKindOf(settings.kinds.value, prayer);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  prayerName(text, prayer),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                SegmentedButton<AlertKind>(
                  segments: [
                    for (final choice in AlertKind.values)
                      ButtonSegment(
                        value: choice,
                        label: Text(_kindName(text, choice)),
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
                    value: settings.reminders.value[prayer],
                    isExpanded: true,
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
          ),
        );
      },
    );
  }
}

String _kindName(AppLocalizations text, AlertKind kind) => switch (kind) {
  AlertKind.sound => text.alertSound,
  AlertKind.silent => text.alertSilent,
  AlertKind.off => text.alertOff,
};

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
