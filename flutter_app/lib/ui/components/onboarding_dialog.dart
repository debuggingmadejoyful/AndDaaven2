import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/changelog/changelog.dart';
import '../../data/providers.dart';
import '../../data/tefilla/nusach.dart';
import '../navigation.dart';
import 'whats_new_dialog.dart';

class NusachChoice {
  const NusachChoice(this.nusach);

  final Nusach nusach;
}

const List<NusachChoice> nusachChoices = [
  NusachChoice(Nusach.ashkenaz),
  NusachChoice(Nusach.sefard),
  NusachChoice(Nusach.edotHamizrach),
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
                            child: Text(choice.nusach.displayName, style: theme.textTheme.bodyLarge),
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
                value: _showInstructions,
                onChanged: (value) => setState(() => _showInstructions = value),
              ),
              if (_showInstructions)
                _OnboardingToggleRow(
                  key: const ValueKey('onboarding-instructions-english'),
                  label: 'Instructions in English',
                  value: _showInstructionsInEnglish,
                  onChanged: (value) => setState(() => _showInstructionsInEnglish = value),
                ),
              _OnboardingToggleRow(
                key: const ValueKey('onboarding-show-translation'),
                label: 'Show translation',
                value: _showTranslation,
                onChanged: (value) => setState(() => _showTranslation = value),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'You can change these later in Settings.',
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
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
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
    if (!mounted || _shown) return;
    _shown = true;
    final prefs = ref.read(preferencesProvider);
    final notifier = ref.read(preferencesProvider.notifier);
    if (!prefs.onboardingDone) {
      final chosen = await OnboardingDialog.show(context) ?? OnboardingChoice.defaults;
      await notifier.setNusach(chosen.nusach);
      await notifier.setShowInstructions(chosen.showInstructions);
      await notifier.setShowInstructionsInEnglish(chosen.showInstructionsInEnglish);
      await notifier.setShowTranslation(chosen.showTranslation);
      await notifier.setLastSeenChangelogVersion(currentChangelogVersion);
      await notifier.setOnboardingDone();
      return;
    }
    final unseen = unseenChangelogReleases(prefs.lastSeenChangelogVersion);
    if (unseen.isNotEmpty) {
      await WhatsNewDialog.show(context, unseen);
      await notifier.setLastSeenChangelogVersion(currentChangelogVersion);
    }
    if (!mounted) return;
    final active = ref.read(preferencesRepositoryProvider).readActiveTefilla(ref.read(clockProvider)());
    if (active != null) {
      openTefilla(context, active);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
