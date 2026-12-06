import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../widgets/matnbebin_widgets.dart';

/// Displays Matnbebin identity, version, architectural principles, and privacy stance.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.screenAboutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const MatnbebinLogo(size: 40),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appName,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(
                          l10n.aboutVersion('1.0.0+1'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.aboutDescription,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.privacyPolicySummaryBody,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
