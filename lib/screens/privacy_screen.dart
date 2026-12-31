import 'package:flutter/material.dart';

import 'package:prayer_times/l10n/app_localizations.dart';

/// The privacy policy (the same text as docs/privacy.md, for Google Play),
/// then where the times come from. It must stay true to the code: a rough
/// location on the phone only, and timetable files from our GitHub Pages
/// site (lib/data/timetable_repository.dart).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sections = [
      (text.privacyCollectTitle, text.privacyCollect),
      (text.privacyLocationTitle, text.privacyLocation),
      (text.privacyDeviceTitle, text.privacyDevice),
      (text.privacyInternetTitle, text.privacyInternet),
      (text.privacyPermissionsTitle, text.privacyPermissions),
      (text.privacySharingTitle, text.privacySharing),
      (text.privacyChildrenTitle, text.privacyChildren),
      (text.privacyDeleteTitle, text.privacyDelete),
      (text.privacyChangesTitle, text.privacyChanges),
      (text.privacyContactTitle, text.privacyContact),
      (text.sourcesTitle, text.sources),
    ];
    return Scaffold(
      resizeToAvoidBottomInset: false, // see stale_keyboard_test.dart
      appBar: AppBar(title: Text(text.privacyPolicy)),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Text(
              text.privacyUpdated,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Text(text.privacyIntro, style: theme.textTheme.bodyLarge),
            for (final (title, body) in sections) ...[
              const SizedBox(height: 24),
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(body, style: theme.textTheme.bodyLarge),
            ],
          ],
        ),
      ),
    );
  }
}
