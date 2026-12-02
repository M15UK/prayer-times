import 'package:flutter/material.dart';

import 'package:prayer_times/data/display_settings.dart';
import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/timetable.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/prayer_name.dart';
import 'package:prayer_times/screens/choice_section.dart';

/// The sheet behind the Times tab's sliders button: which prayers and which
/// worked-out times show. Each tick saves at once.
Future<void> showTimesShownSheet(
  BuildContext context,
  DisplaySettings display,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final text = AppLocalizations.of(context);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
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
  },
);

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
