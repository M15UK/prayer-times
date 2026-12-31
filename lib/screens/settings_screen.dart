import 'package:flutter/material.dart';

import 'package:prayer_times/data/calculation_settings.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/data/widget_channel.dart';
import 'package:prayer_times/l10n/app_language.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/calculation_screen.dart';
import 'package:prayer_times/screens/display_screen.dart';
import 'package:prayer_times/screens/privacy_screen.dart';
import 'package:prayer_times/screens/widgets_screen.dart';

/// The Settings tab: two groups of rows, each with a round icon. The first
/// changes how the times are worked out and shown; the second shares the
/// app and explains its privacy.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.language,
    required this.asrMethod,
    required this.display,
    required this.calculation,
    required this.onChangePlace,
    this.onShare,
    this.widgetTools,
  });

  /// Setting any of these saves it and updates the whole app at once.
  final ValueNotifier<AppLanguage> language;
  final ValueNotifier<AsrMethod> asrMethod;

  /// Theme, colour, time format and times shown (the Display page).
  final DisplaySettings display;

  /// Method, high latitudes and minute changes (with [asrMethod], the
  /// Prayer calculation page).
  final CalculationSettings calculation;

  /// Opens the choice of place (the Times tab's place card does the same).
  final VoidCallback onChangePlace;

  /// Opens the phone's share sheet with the app's link (null: the phone
  /// can't share yet, so the row is left out).
  final VoidCallback? onShare;

  /// The phone's drawing and adding of home-screen widgets (null: it has
  /// none, so the row is left out).
  final WidgetTools? widgetTools;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    void open(Widget page) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Group([
          _Row(
            icon: Icons.calculate_outlined,
            title: text.prayerCalculation,
            onTap: () => open(
              CalculationScreen(calculation: calculation, asrMethod: asrMethod),
            ),
          ),
          _Row(
            icon: Icons.place_outlined,
            title: text.location,
            onTap: onChangePlace,
          ),
          _Row(
            icon: Icons.palette_outlined,
            title: text.display,
            onTap: () =>
                open(DisplayScreen(display: display, language: language)),
          ),
          if (widgetTools case final tools?)
            _Row(
              icon: Icons.widgets_outlined,
              title: text.widgets,
              onTap: () =>
                  open(WidgetsScreen(looks: display.widgetLooks, tools: tools)),
            ),
        ]),
        const SizedBox(height: 16),
        _Group([
          if (onShare case final share?)
            _Row(
              icon: Icons.share_outlined,
              title: text.shareApp,
              onTap: share,
            ),
          _Row(
            icon: Icons.privacy_tip_outlined,
            title: text.privacyPolicy,
            onTap: () => open(const PrivacyScreen()),
          ),
        ]),
      ],
    );
  }
}

/// Rows on one rounded card, with thin lines between them.
class _Group extends StatelessWidget {
  const _Group(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) const Divider(height: 1),
          row,
        ],
      ],
    ),
  );
}

/// A round icon, a title and an arrow.
class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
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
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
