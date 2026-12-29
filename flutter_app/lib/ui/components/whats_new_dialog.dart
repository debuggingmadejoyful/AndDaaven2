import 'package:flutter/material.dart';

import '../../data/changelog/changelog.dart';
import '../preferences/preference_widgets.dart';
import '../theme/app_theme.dart';

class WhatsNewDialog extends StatelessWidget {
  const WhatsNewDialog({super.key, required this.releases});

  final List<ChangelogRelease> releases;

  static Future<void> show(BuildContext context, List<ChangelogRelease> releases) => showDialog<void>(
        context: context,
        builder: (_) => WhatsNewDialog(releases: releases),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final single = releases.length == 1 ? releases.first : null;
    return AlertDialog(
      title: Text(single != null ? "What's new in ${single.version}" : "What's new"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < releases.length; i++) ...[
              if (single == null) ...[
                if (i > 0) const SizedBox(height: 12),
                Text(
                  'Version ${releases[i].version}',
                  style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary),
                ),
                const SizedBox(height: 6),
              ],
              for (final item in releases[i].changes) _BulletLine(text: item),
              if (releases[i].note != null) _NoteLine(text: releases[i].note!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Got it'),
        ),
      ],
    );
  }
}

class ChangelogScreen extends StatelessWidget {
  const ChangelogScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text("What's new")),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < changelogReleases.length; i++) ...[
                      SectionHeading('Version ${changelogReleases[i].version}', first: i == 0),
                      PreferenceCard(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final item in changelogReleases[i].changes) _BulletLine(text: item),
                                if (changelogReleases[i].note != null) _NoteLine(text: changelogReleases[i].note!),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•  ', style: context.composeBody(fontSize: 14, color: Theme.of(context).colorScheme.primary)),
          Expanded(child: Text(text, style: context.composeBody(fontSize: 14, color: color))),
        ],
      ),
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Text(
          text,
          style: context
              .composeBody(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)
              .copyWith(fontStyle: FontStyle.italic),
        ),
      );
}
