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

class OnboardingDialog extends StatefulWidget {
  const OnboardingDialog({super.key});

  static Future<Nusach?> show(BuildContext context) => showDialog<Nusach>(
        context: context,
        builder: (_) => const OnboardingDialog(),
      );

  @override
  State<OnboardingDialog> createState() => _OnboardingDialogState();
}

class _OnboardingDialogState extends State<OnboardingDialog> {
  Nusach _selected = Nusach.ashkenaz;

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
                                Text(choice.nusach.displayName, style: theme.textTheme.bodyLarge?.copyWith(color: muted)),
                                Text(choice.description, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'You can change this anytime in Preferences. All texts are bundled with the app and work offline.',
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(_selected),
          child: const Text('Continue'),
        ),
      ],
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
    final chosen = await OnboardingDialog.show(context);
    final notifier = ref.read(preferencesProvider.notifier);
    await notifier.setNusach(chosen ?? Nusach.ashkenaz);
    await notifier.setOnboardingDone();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
