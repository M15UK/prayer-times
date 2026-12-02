import 'package:flutter/material.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/l10n/app_language.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/screens/choice_section.dart';

/// The Display page: language, theme, colour and time format. Each
/// choice saves at once and updates the app (and widgets) straight away.
class DisplayScreen extends StatelessWidget {
  const DisplayScreen({
    super.key,
    required this.display,
    required this.language,
  });

  final DisplaySettings display;

  /// The app's language: the phone's, English or Arabic.
  final ValueNotifier<AppLanguage> language;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.display)),
      body: ListView(
        children: [
          ChoiceSection(
            heading: text.language,
            setting: language,
            options: [
              (AppLanguage.phone, text.languagePhone, null),
              // Each language is named in itself, so anyone can find theirs.
              (AppLanguage.english, 'English', null),
              (AppLanguage.arabic, 'العربية', null),
            ],
          ),
          const Divider(),
          ChoiceSection(
            heading: text.theme,
            setting: display.themeMode,
            options: [
              (ThemeMode.system, text.asPhone, null),
              (ThemeMode.light, text.themeLight, null),
              (ThemeMode.dark, text.themeDark, null),
            ],
          ),
          const Divider(),
          ChoiceSection(
            heading: text.colour,
            hint: text.colourHint,
            setting: display.colour,
            options: [
              (AppColour.teal, text.colourTeal, null),
              (AppColour.blue, text.colourBlue, null),
              (AppColour.green, text.colourGreen, null),
              (AppColour.purple, text.colourPurple, null),
              (AppColour.amber, text.colourAmber, null),
              (
                AppColour.wallpaper,
                text.colourWallpaper,
                text.colourWallpaperHint,
              ),
            ],
          ),
          const Divider(),
          ChoiceSection(
            heading: text.timeFormat,
            setting: display.clock,
            options: [
              // Flutter learns of a change to the phone's own setting only
              // when the app next starts (the widgets see it at once).
              (ClockFormat.phone, text.asPhone, text.asPhoneClockHint),
              (ClockFormat.twelveHour, text.timeFormat12, null),
              (ClockFormat.twentyFourHour, text.timeFormat24, null),
            ],
          ),
        ],
      ),
    );
  }
}
