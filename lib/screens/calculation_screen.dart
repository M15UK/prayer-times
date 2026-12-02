import 'package:flutter/material.dart';

import 'package:prayer_times/data/calculated_timetable.dart';
import 'package:prayer_times/data/calculation_settings.dart';
import 'package:prayer_times/data/source_line.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/bidi_text.dart';
import 'package:prayer_times/screens/choice_section.dart';
import 'package:prayer_times/screens/custom_angles_section.dart';
import 'package:prayer_times/screens/minute_changes_section.dart';

/// The Prayer calculation page: four rows, each showing its current
/// choice: the method (a list), Asr and the high-latitude rule (a short
/// choice each), and minute changes (a page). Each choice saves at once and
/// the times are worked out again.
class CalculationScreen extends StatelessWidget {
  const CalculationScreen({
    super.key,
    required this.calculation,
    required this.asrMethod,
  });

  final CalculationSettings calculation;
  final ValueNotifier<AsrMethod> asrMethod;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    void open(String title, Widget section) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: ListView(children: [section]),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(text.prayerCalculation)),
      body: ListenableBuilder(
        listenable: Listenable.merge([calculation.changes, asrMethod]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _Row(
                    icon: Icons.menu_book_outlined,
                    title: text.method,
                    value: _methodTitle(text, calculation.method.value),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _MethodScreen(calculation: calculation),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _Row(
                    icon: Icons.wb_sunny_outlined,
                    title: text.asrTime,
                    value: switch (asrMethod.value) {
                      AsrMethod.standard => text.asrStandard,
                      AsrMethod.hanafi => text.asrHanafiOption,
                    },
                    onTap: () => _choose(
                      context,
                      ChoiceSection(
                        heading: text.asrTime,
                        setting: asrMethod,
                        options: [
                          (
                            AsrMethod.standard,
                            text.asrStandard,
                            text.asrStandardHint,
                          ),
                          (
                            AsrMethod.hanafi,
                            text.asrHanafiOption,
                            text.asrHanafiHint,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _Row(
                    icon: Icons.public,
                    title: text.highLatitude,
                    value: _latitudeName(text, calculation.highLatitude.value),
                    onTap: () => _choose(
                      context,
                      ChoiceSection(
                        heading: text.highLatitude,
                        hint: text.highLatitudeHint,
                        setting: calculation.highLatitude,
                        options: [
                          for (final rule in HighLatitude.values)
                            (
                              rule,
                              _latitudeName(text, rule),
                              _latitudeHint(text, rule),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _Row(
                    icon: Icons.more_time,
                    title: text.minuteChanges,
                    value: calculation.minutes.value.isEmpty
                        ? text.noMinuteChanges
                        : minuteChanges(calculation.minutes.value, text),
                    onTap: () => open(
                      text.minuteChanges,
                      MinuteChangesSection(
                        key: const Key('minuteChanges'),
                        minutes: calculation.minutes,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A short choice in a dialog; it saves as soon as it is tapped.
Future<void> _choose(BuildContext context, Widget choice) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    contentPadding: const EdgeInsets.only(top: 8),
    content: SingleChildScrollView(child: choice),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(MaterialLocalizations.of(context).okButtonLabel),
      ),
    ],
  ),
);

/// A round icon, a title with its current choice under it, and an arrow.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        backgroundColor: colours.primaryContainer,
        foregroundColor: colours.onPrimaryContainer,
        child: Icon(icon),
      ),
      title: Text(title),
      subtitle: Text(value),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

/// Every method as a card, the chosen one filled. Automatic uses official
/// timetables where there are some; any other method is used everywhere.
class _MethodScreen extends StatelessWidget {
  const _MethodScreen({required this.calculation});

  final CalculationSettings calculation;

  void _openCustom(BuildContext context) {
    final text = AppLocalizations.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(text.customAngles)),
          body: ListView(
            children: [
              CustomAnglesSection(
                key: const Key('customAngles'),
                custom: calculation.custom,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.method)),
      body: ListenableBuilder(
        // The Custom method's hint shows the user's own angles.
        listenable: Listenable.merge([calculation.method, calculation.custom]),
        builder: (context, _) {
          final chosen = calculation.method.value;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _MethodCard(
                icon: Icons.verified_outlined,
                title: text.methodAutomatic,
                hint: text.methodAutomaticHint,
                selected: chosen == null,
                onTap: () {
                  calculation.officialFirst.value = true;
                  calculation.method.value = null;
                },
              ),
              for (final method in CalculatedMethod.values)
                _MethodCard(
                  icon: method == CalculatedMethod.custom
                      ? Icons.tune
                      : Icons.calculate_outlined,
                  title: _methodTitle(text, method),
                  hint: _methodHint(text, method, calculation.custom.value),
                  selected: chosen == method,
                  onTap: () {
                    calculation.officialFirst.value = false;
                    calculation.method.value = method;
                    if (method == CalculatedMethod.custom) {
                      _openCustom(context);
                    }
                  },
                  trailing: method == CalculatedMethod.custom
                      ? IconButton(
                          icon: const Icon(Icons.settings_outlined),
                          tooltip: text.customAngles,
                          onPressed: () => _openCustom(context),
                        )
                      : null,
                ),
            ],
          );
        },
      ),
    );
  }
}

/// One method: a round icon, its name and angles. The chosen one is filled,
/// and screen readers hear that it is selected.
class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    return Card(
      color: selected ? colours.primaryContainer : null,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        selected: selected,
        leading: CircleAvatar(
          backgroundColor: selected
              ? colours.primary
              : colours.secondaryContainer,
          foregroundColor: selected
              ? colours.onPrimary
              : colours.onSecondaryContainer,
          child: Icon(icon),
        ),
        title: Text(title),
        subtitle: Text(hint),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}

String _methodTitle(AppLocalizations text, CalculatedMethod? method) =>
    method == null ? text.methodAutomatic : text.methodName(method.name);

String _latitudeName(AppLocalizations text, HighLatitude rule) =>
    switch (rule) {
      HighLatitude.automatic => text.methodAutomatic,
      HighLatitude.middleOfTheNight => text.middleOfTheNight,
      HighLatitude.seventhOfTheNight => text.seventhOfTheNight,
      HighLatitude.twilightAngle => text.twilightAngle,
    };

String? _latitudeHint(AppLocalizations text, HighLatitude rule) =>
    switch (rule) {
      HighLatitude.automatic => text.highLatitudeAutomaticHint,
      HighLatitude.middleOfTheNight => text.middleOfTheNightHint,
      _ => null,
    };

/// "Fajr 18°, Isha 17°, Dhuhr +1 min": [method]'s angles (or Isha minutes,
/// or Maghrib angle), its own minute corrections, and a warning where the
/// organisation hasn't confirmed the angles.
String _methodHint(
  AppLocalizations text,
  CalculatedMethod method,
  MethodAngles custom,
) {
  final angles = anglesOf(method, custom: custom);
  final corrections = methodCorrections(method);
  return [
    text.angleOf(text.prayerFajr, degrees(angles.fajrAngle)),
    if (angles.maghribAngle case final maghrib?)
      text.angleOf(text.prayerMaghrib, degrees(maghrib)),
    if (angles.ishaMinutes case final minutes?)
      text.minutesAfterSunset(text.prayerIsha, minutes)
    else
      text.angleOf(text.prayerIsha, degrees(angles.ishaAngle)),
    // The library limits this method's Fajr and Isha by the season.
    if (method == CalculatedMethod.moonsightingCommittee) text.limitedBySeason,
    if (corrections.isNotEmpty) minuteChanges(corrections, text),
    if (unconfirmedAngles.contains(method)) text.anglesUnconfirmed,
  ].join(text.listSeparator);
}
