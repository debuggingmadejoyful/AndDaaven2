import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/tefilla/nusach.dart';

class NusachChoice {
  const NusachChoice(this.nusach, this.description);

  final Nusach nusach;
  final String description;
}

const List<NusachChoice> nusachChoices = [
  NusachChoice(Nusach.ashkenaz, 'The Ashkenazi rite, with English translation.'),
  NusachChoice(Nusach.sefard, 'Nusach Sefard as used in Chassidic communities, with English translation.'),
  NusachChoice(Nusach.edotHamizrach, 'The Sephardi and Mizrachi rite. English where available.'),
];

class OnboardingChoice {
  const OnboardingChoice({
    required this.nusach,
    required this.showInstructions,
    required this.showInstructionsInEnglish,
    required this.showTranslation,
  });

  static const OnboardingChoice defaults = OnboardingChoice(
    nusach: Nusach.ashkenaz,
    showInstructions: true,
    showInstructionsInEnglish: true,
    showTranslation: false,
  );

  final Nusach nusach;
  final bool showInstructions;
  final bool showInstructionsInEnglish;
  final bool showTranslation;
}

class OnboardingDialog extends StatefulWidget {
  const OnboardingDialog({super.key});

  static Future<OnboardingChoice?> show(BuildContext context) => showDialog<OnboardingChoice>(
        context: context,
        builder: (_) => const OnboardingDialog(),
      );

  @override
  State<OnboardingDialog> createState() => _OnboardingDialogState();
}

class _OnboardingDialogState extends State<OnboardingDialog> {
  Nusach _selected = OnboardingChoice.defaults.nusach;
  bool _showInstructions = OnboardingChoice.defaults.showInstructions;
  bool _showInstructionsInEnglish = OnboardingChoice.defaults.showInstructionsInEnglish;
  bool _showTranslation = OnboardingChoice.defaults.showTranslation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return AlertDialog(
      title: const Text('Choose your nusach'),
      content: SingleChildScrollView(
        child: RadioGroup<Nusach>(
          groupValue: _selected,
          onChanged: (value) => setState(() => _selected = value ?? _selected),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final choice in nusachChoices)
                InkWell(
                  key: ValueKey('onboarding-${choice.nusach.id}'),
                  onTap: () => setState(() => _selected = choice.nusach),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Radio<Nusach>(
                          value: choice.nusach,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(choice.nusach.displayName, style: theme.textTheme.bodyLarge),
                                Text(choice.description, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1),
              ),
              _OnboardingToggleRow(
                key: const ValueKey('onboarding-show-instructions'),
                label: 'Show instructions',
                subtitle: 'Directions such as when to bow or what to add',
                value: _showInstructions,
                onChanged: (value) => setState(() => _showInstructions = value),
              ),
              if (_showInstructions)
                _OnboardingToggleRow(
                  key: const ValueKey('onboarding-instructions-english'),
                  label: 'Instructions in English',
                  subtitle: 'Show English instructions where available',
                  value: _showInstructionsInEnglish,
                  onChanged: (value) => setState(() => _showInstructionsInEnglish = value),
                ),
              _OnboardingToggleRow(
                key: const ValueKey('onboarding-show-translation'),
                label: 'Show translation',
                subtitle: 'English translation of the prayers',
                value: _showTranslation,
                onChanged: (value) => setState(() => _showTranslation = value),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'You can change these anytime in Preferences. All texts are bundled with the app and work offline.',
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(
            OnboardingChoice(
              nusach: _selected,
              showInstructions: _showInstructions,
              showInstructionsInEnglish: _showInstructionsInEnglish,
              showTranslation: _showTranslation,
            ),
          ),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}

class _OnboardingToggleRow extends StatelessWidget {
  const _OnboardingToggleRow({
    super.key,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.bodyMedium),
                  Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class OnboardingGate extends ConsumerStatefulWidget {
  const OnboardingGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends ConsumerState<OnboardingGate> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
  }

  Future<void> _maybeShow() async {
    if (!mounted || _shown || ref.read(preferencesProvider).onboardingDone) return;
    _shown = true;
    final chosen = await OnboardingDialog.show(context) ?? OnboardingChoice.defaults;
    final notifier = ref.read(preferencesProvider.notifier);
    await notifier.setNusach(chosen.nusach);
    await notifier.setShowInstructions(chosen.showInstructions);
    await notifier.setShowInstructionsInEnglish(chosen.showInstructionsInEnglish);
    await notifier.setShowTranslation(chosen.showTranslation);
    await notifier.setOnboardingDone();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
