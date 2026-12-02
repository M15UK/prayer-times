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
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final base = DefaultTextStyle.of(context).style.merge(style);
    final marker = TextStyle(
      fontSize: (base.fontSize ?? 14) * 0.7,
      color: base.color?.withValues(alpha: 0.75),
    );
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
    return Text.rich(
      TextSpan(children: spans),
      style: base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}

/// [child] at the end of a row, never wider than [share] of the row: on a
/// narrow phone (or long Arabic or 12-hour times) it shrinks a little
/// rather than push the row past the screen edge.
class FitAtEnd extends StatelessWidget {
  const FitAtEnd({
    super.key,
    required this.rowWidth,
    required this.child,
    this.share = 0.55,
  });

  final double rowWidth;
  final double share;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: rowWidth * share),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerEnd,
      child: child,
    ),
  );
}

/// Small, spaced capitals for a short heading ("NEXT PRAYER"). Arabic has no
/// capitals, and spacing would pull its joined letters apart, so it gets
/// none.
TextStyle? smallCaps(BuildContext context, TextStyle? style) => style?.copyWith(
  letterSpacing: Localizations.localeOf(context).languageCode == 'ar' ? 0 : 1.3,
);
