import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/liturgy/liturgy_engine.dart';
import '../../data/preferences/app_preferences.dart';
import '../../data/providers.dart';
import '../../data/tefilla/optional_passages.dart';
import '../../data/tefilla/tefilla_type.dart';
import 'preference_widgets.dart';

class OptionalPassagesScreen extends ConsumerWidget {
  const OptionalPassagesScreen({super.key});

  static const List<TefillaType> _groupOrder = [
    TefillaType.shacharit,
    TefillaType.mincha,
    TefillaType.maariv,
    TefillaType.berachot,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    final notifier = ref.read(preferencesProvider.notifier);
    final nusach = preferences.nusach;
    final passages = optionalPassagesForNusach(nusach);
    final curatedIds = curatedOptionalGroupIds(nusach);
    final otherHidden = [
      for (final id in preferences.hiddenSections)
        if (!curatedIds.contains(id)) id,
    ]..sort();
    final hasHidden = preferences.hiddenPassagesCountFor(nusach) > 0;
    final prayerWord = nusach.usesTefillaTerm ? 'tefilla' : 'davening';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hide / show sections'),
        actions: [
          if (hasHidden)
            TextButton(
              key: const ValueKey('pref-optional-reset'),
              onPressed: notifier.resetHiddenSections,
              child: const Text('Reset'),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading('Hidden sections', first: true),
                  PreferenceCard(
                    children: [
                      PreferenceSwitchRow(
                        key: const ValueKey('pref-show-hidden-stubs'),
                        label: 'Show collapsed heading when hidden',
                        subtitle: 'Tap the heading while reading to expand for the current session',
                        value: preferences.showHiddenSectionStubs,
                        onChanged: notifier.setShowHiddenSectionStubs,
                      ),
                    ],
                  ),
                  for (final type in _groupOrder)
                    ..._buildGroup(
                      type: type,
                      passages: passages,
                      preferences: preferences,
                      notifier: notifier,
                    ),
                  if (otherHidden.isNotEmpty) ...[
                    const SectionHeading('Other hidden sections'),
                    PreferenceCard(
                      children: [
                        for (final groupId in otherHidden)
                          PreferenceSwitchRow(
                            key: ValueKey('pref-optional-other-$groupId'),
                            label: displayLabelForGroupId(groupId),
                            value: false,
                            onChanged: (show) {
                              if (show) notifier.setSectionHidden(groupId, false);
                            },
                          ),
                      ],
                    ),
                  ],
                  HelpText(
                    'Turn a section off to hide it from your $prayerWord. '
                    'You can also hide or show any section from the Sections list while reading.',
                    top: 10,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildGroup({
    required TefillaType type,
    required List<OptionalPassage> passages,
    required AppPreferences preferences,
    required PreferencesNotifier notifier,
  }) {
    final matching = [
      for (final passage in passages)
        if (passage.tefilla == type) passage,
    ];
    if (matching.isEmpty) return const [];
    final headingTitle = type == TefillaType.berachot ? 'Birkat HaMazon' : type.englishName;
    return [
      SectionHeading(headingTitle),
      PreferenceCard(
        children: [
          for (final passage in matching)
            PreferenceSwitchRow(
              key: ValueKey('pref-optional-${passage.id}'),
              label: passage.title,
              subtitle: passage.titleHe,
              value: passage.condition != null
                  ? preferences.overrideFor(passage.condition!) != ConditionOverride.hide
                  : !preferences.isSectionHidden(passage.id),
              onChanged: (show) {
                if (passage.condition != null) {
                  notifier.setConditionOverride(
                    passage.condition!,
                    show ? ConditionOverride.auto : ConditionOverride.hide,
                  );
                } else {
                  notifier.setSectionHidden(passage.id, !show);
                }
              },
            ),
        ],
      ),
    ];
  }
}
