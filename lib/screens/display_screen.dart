import 'package:flutter/material.dart';

import 'package:prayer_times/data/app_colour.dart';
import 'package:prayer_times/data/clock_format.dart';
import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/choice_section.dart';

/// The Display page: theme, colour, time format and which times show. Each
/// choice saves at once and updates the app (and widgets) straight away.
class DisplayScreen extends StatelessWidget {
  const DisplayScreen({super.key, required this.display});

  final DisplaySettings display;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(text.display)),
      body: ListView(
        children: [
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
          const Divider(),
          _TimesShown(
            heading: text.timesShown,
            hint: text.timesShownHint,
            hidden: display.hiddenTimes,
            times: Prayer.values,
            nameOf: (prayer) => prayerName(text, prayer),
          ),
          const Divider(),
          _TimesShown(
            heading: text.extraTimesShown,
            hidden: display.hiddenExtras,
            times: ExtraTime.values,
            nameOf: (time) => _extraName(text, time),
          ),
        ],
      ),
    );
  }
}

/// A tick box per time; unticked times are left out (the prayers from the
/// list and the widgets, the worked-out times from the home screen).
class _TimesShown<T extends Enum> extends StatelessWidget {
  const _TimesShown({
    required this.heading,
    required this.hidden,
    required this.times,
    required this.nameOf,
    this.hint,
  });

  final String heading;
  final String? hint;
  final ValueNotifier<Set<T>> hidden;
  final List<T> times;
  final String Function(T time) nameOf;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: hidden,
      builder: (context, hiddenNow, _) => Column(
        children: [
          SectionHeading(heading, hint: hint),
          for (final time in times)
            CheckboxListTile(
              title: Text(nameOf(time)),
              value: !hiddenNow.contains(time),
              // A new set each time, which also saves it.
              onChanged: (shown) => hidden.value = shown == true
                  ? (Set.of(hiddenNow)..remove(time))
                  : {...hiddenNow, time},
            ),
        ],
      ),
    );
  }
}

String _extraName(AppLocalizations text, ExtraTime time) => switch (time) {
  ExtraTime.imsak => text.imsak,
  ExtraTime.suhoorEnd => text.suhoorEnd,
  ExtraTime.forbidden => text.forbiddenTimes,
  ExtraTime.midnight => text.islamicMidnight,
  ExtraTime.lastThird => text.lastThird,
};
