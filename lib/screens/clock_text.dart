import 'package:flutter/material.dart';

import 'package:prayer_times/l10n/app_localizations.dart';

/// A time or range as formatted text ("6:00 AM–7:42 AM", or 24-hour), with
/// the AM/PM markers (ص/م in Arabic) smaller and fainter so the digits stand
/// out. Digits keep an even width, so times line up. Screen readers hear the
/// plain text.
class ClockText extends StatelessWidget {
  const ClockText(this.time, {super.key, this.style});

  final String time;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) =>
      Text.rich(clockSpan(context, time, style));
}

/// [time] as styled text, the AM/PM markers small and faint: what
/// [ClockText] shows, and what the times list measures to line up columns.
TextSpan clockSpan(BuildContext context, String time, TextStyle? style) {
  final text = AppLocalizations.of(context);
  final base = DefaultTextStyle.of(context).style
      .merge(style)
      .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  final marker = clockMarkerStyle(base);
  final markers = RegExp(
    ' (${RegExp.escape(text.am)}|${RegExp.escape(text.pm)})',
  );
  final spans = <TextSpan>[];
  var start = 0;
  for (final match in markers.allMatches(time)) {
    spans
      ..add(TextSpan(text: time.substring(start, match.start)))
      ..add(TextSpan(text: match[0], style: marker));
    start = match.end;
  }
  spans.add(TextSpan(text: time.substring(start)));
  return TextSpan(style: base, children: spans);
}

/// How AM and PM (ص and م) look beside a time drawn in [base]: smaller and
/// fainter, so the digits stand out.
TextStyle clockMarkerStyle(TextStyle base) => TextStyle(
  fontSize: (base.fontSize ?? 14) * 0.7,
  color: base.color?.withValues(alpha: 0.75),
);

/// Small, spaced capitals for a short heading ("NEXT PRAYER"). Arabic has no
/// capitals, and spacing would pull its joined letters apart, so it gets
/// none.
TextStyle? smallCaps(BuildContext context, TextStyle? style) => style?.copyWith(
  letterSpacing: Localizations.localeOf(context).languageCode == 'ar' ? 0 : 1.3,
);
