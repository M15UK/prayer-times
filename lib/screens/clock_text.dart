import 'package:flutter/material.dart';

import 'package:prayer_times/l10n/app_localizations.dart';

/// Digits of one width, so times line up under each other. The app's font has
/// them for Western and Arabic digits alike (added by
/// tool/add_even_digits.py; the font as published has none).
const evenDigits = [FontFeature.tabularFigures()];

/// Digits as wide as their own shapes, for one big clock on its own: in even
/// widths, a large Arabic ١ stands too far from its neighbours.
const naturalDigits = <FontFeature>[];

/// A time or range as formatted text ("6:00 AM–7:42 AM", or 24-hour), with
/// the AM/PM markers (ص/م in Arabic) smaller and fainter so the digits stand
/// out. Digits keep an even width, so times line up, unless [style] asks for
/// [naturalDigits]. Screen readers hear the plain text.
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
  final merged = DefaultTextStyle.of(context).style.merge(style);
  final base = merged.copyWith(fontFeatures: merged.fontFeatures ?? evenDigits);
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
