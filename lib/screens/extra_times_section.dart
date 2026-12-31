import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:prayer_times/data/extra_times.dart';
import 'package:prayer_times/data/prayer_clock.dart';
import 'package:prayer_times/l10n/app_localizations.dart';
import 'package:prayer_times/l10n/format_clock.dart';
import 'package:prayer_times/screens/choice_section.dart';

/// The times worked out from the day's prayer times (Imsak, Suhoor end, the
/// forbidden times, Islamic midnight, the last third of the night), headed
/// so they are never taken for the source's own times. Hidden ones are
/// left out; nothing shows if all are.
class ExtraTimesSection extends StatelessWidget {
  const ExtraTimesSection({
    super.key,
    required this.extras,
    required this.hidden,
    required this.is24Hour,
  });

  final DayExtras extras;
  final Set<ExtraTime> hidden;
  final bool is24Hour;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    String clock(tz.TZDateTime moment) =>
        formatClock(clockTimeOf(moment), is24Hour: is24Hour, text: text);
    String span(TimeSpan span) =>
        text.timeSpan(clock(span.from), clock(span.to));
    final (:afterSunrise, :beforeDhuhr, :beforeMaghrib) = extras.forbidden;
    final rows = [
      if (!hidden.contains(ExtraTime.imsak))
        _row(text.imsak, clock(extras.imsak), hint: text.imsakHint),
      if (!hidden.contains(ExtraTime.suhoorEnd))
        _row(text.suhoorEnd, clock(extras.suhoorEnd)),
      if (!hidden.contains(ExtraTime.forbidden)) ...[
        SectionHeading(text.forbiddenTimes, hint: text.forbiddenNote),
        _row(text.forbiddenAfterSunrise, span(afterSunrise)),
        _row(text.forbiddenBeforeDhuhr, span(beforeDhuhr)),
        _row(text.forbiddenBeforeMaghrib, span(beforeMaghrib)),
      ],
      if (extras.midnight case final midnight?
          when !hidden.contains(ExtraTime.midnight))
        _row(text.islamicMidnight, clock(midnight)),
      if (extras.lastThird case final lastThird?
          when !hidden.contains(ExtraTime.lastThird))
        _row(text.lastThird, clock(lastThird)),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        SectionHeading(text.workedOut, hint: text.workedOutHint),
        ...rows,
      ],
    );
  }

  Widget _row(String title, String time, {String? hint}) => ListTile(
    dense: true,
    title: Text(title),
    subtitle: hint == null ? null : Text(hint),
    trailing: Text(time),
  );
}
