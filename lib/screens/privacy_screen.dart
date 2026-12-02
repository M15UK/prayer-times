import 'package:flutter/material.dart';

import 'package:prayer_times/l10n/app_localizations.dart';

/// Where the times come from, with each source's full credit, then what the
/// app keeps and sends, in plain words. It must stay true to the code: a
/// rough location on the phone only, and timetable files from our GitHub
/// Pages site (lib/data/timetable_repository.dart).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final sections = [
      (text.sourcesTitle, text.sources),
      (text.privacyKeepsTitle, text.privacyKeeps),
      (text.privacyLocationTitle, text.privacyLocation),
      (text.privacySendsTitle, text.privacySends),
      (text.privacyNeverTitle, text.privacyNever),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(text.privacyPolicy)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final (title, body) in sections) ...[
            Text(title, style: textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(body, style: textTheme.bodyLarge),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}
