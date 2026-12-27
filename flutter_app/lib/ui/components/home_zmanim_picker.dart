import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/calendar/zmanim_calculator.dart';
import '../../data/providers.dart';
import 'hebrew_text.dart';

class HomeZmanimPickerSheet extends ConsumerWidget {
  const HomeZmanimPickerSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => const HomeZmanimPickerSheet(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(preferencesProvider.select((p) => p.homeZmanim));
    final notifier = ref.read(preferencesProvider.notifier);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final media = MediaQuery.of(context);

    return SizedBox(
      height: media.size.height * 0.78,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Home screen zmanim', style: theme.textTheme.titleMedium),
                      Text(
                        '${selected.length} selected',
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const ValueKey('home-zmanim-reset'),
                  onPressed: () => notifier.setHomeZmanim(Zman.defaultHomeZmanim),
                  child: const Text('Reset'),
                ),
                FilledButton.tonal(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.only(bottom: media.padding.bottom + 16),
              itemCount: Zman.values.length,
              itemBuilder: (context, index) {
                final zman = Zman.values[index];
                final checked = selected.contains(zman);
                return CheckboxListTile(
                  key: ValueKey('home-zman-option-${zman.key}'),
                  value: checked,
                  onChanged: (value) {
                    if (value == null) return;
                    final next = selected.toSet();
                    if (value) {
                      next.add(zman);
                    } else if (next.length > 1) {
                      next.remove(zman);
                    }
                    notifier.setHomeZmanim(next);
                  },
                  title: Text(zman.englishName),
                  subtitle: HebrewText(
                    zman.hebrewName,
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  controlAffinity: ListTileControlAffinity.trailing,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
