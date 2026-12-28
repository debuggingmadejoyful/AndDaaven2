import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/liturgy/liturgy_engine.dart';
import '../../data/providers.dart';
import '../../data/tefilla/tefilla_condition.dart';
import 'preference_widgets.dart';

class DaveningOverridesScreen extends ConsumerWidget {
  const DaveningOverridesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    final notifier = ref.read(preferencesProvider.notifier);
    final hasCustom = preferences.rainOverride != RainOverride.auto || preferences.conditionOverrides.isNotEmpty;

    Future<void> resetAll() async {
      await notifier.setRainOverride(RainOverride.auto);
      for (final condition in preferences.conditionOverrides.keys.toList()) {
        await notifier.setConditionOverride(condition, ConditionOverride.auto);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(preferences.nusach.overridesLabel),
        actions: [
          if (hasCustom)
            TextButton(
              key: const ValueKey('pref-overrides-reset'),
              onPressed: resetAll,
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
                  const SectionHeading('Seasonal', first: true),
                  PreferenceCard(
                    children: [
                      PreferenceDropdownRow<RainOverride>(
                        key: const ValueKey('pref-rain'),
                        label: 'Rain texts',
                        value: preferences.rainOverride.displayName,
                        options: [
                          for (final override in RainOverride.values) PreferenceOption(override.displayName, override),
                        ],
                        onSelected: notifier.setRainOverride,
                      ),
                    ],
                  ),
                  const SectionHeading('Per-insertion overrides'),
                  PreferenceCard(
                    children: [
                      for (final condition in TefillaCondition.values)
                        ConditionOverrideRow<ConditionOverride>(
                          key: ValueKey('pref-condition-${condition.key}'),
                          label: condition.displayName,
                          value: preferences.overrideFor(condition).displayName,
                          highlighted: preferences.overrideFor(condition) != ConditionOverride.auto,
                          options: [
                            for (final override in ConditionOverride.values)
                              PreferenceOption(override.displayName, override),
                          ],
                          onSelected: (override) => notifier.setConditionOverride(condition, override),
                        ),
                    ],
                  ),
                  const HelpText(
                    '"Always said" shows an insertion every day. "Never said" always hides it. '
                    "Use these if a rule disagrees with your community's custom.",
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
}
