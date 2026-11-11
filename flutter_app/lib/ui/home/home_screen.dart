import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/tefilla/tefilla_type.dart';
import '../components/app_drawer.dart';
import '../components/book_glyph.dart';
import '../components/hebrew_text.dart';
import '../navigation.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(liturgicalDayProvider).value;
    final theme = Theme.of(context);
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: BrandTopAppBar(
        title: 'Davening Made Joyful',
        actions: [
          MenuAnchor(
            alignmentOffset: const Offset(-64, 0),
            menuChildren: [
              MenuItemButton(
                onPressed: () => openPreferences(context),
                child: const Text('Settings'),
              ),
            ],
            builder: (context, controller, _) => IconButton(
              tooltip: 'Settings menu',
              icon: const Icon(Icons.more_vert),
              onPressed: () => controller.isOpen ? controller.close() : controller.open(),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (day != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                children: [
                  HebrewText(day.hebrewDate, style: theme.textTheme.titleLarge),
                  Text(
                    day.parsha.isEmpty ? day.englishDate : '${day.englishDate} · Parashat ${day.parsha}',
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          const TefillaButtons(),
        ],
      ),
    );
  }
}

class TefillaButtons extends StatelessWidget {
  const TefillaButtons({super.key});

  static const List<(TefillaType, String)> buttons = [
    (TefillaType.shacharit, 'Shacharit שחרית'),
    (TefillaType.mincha, 'Mincha מנחה'),
    (TefillaType.maariv, "Ma'ariv מעריב"),
    (TefillaType.berachot, 'Berachot ברכות'),
  ];

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (type, label) in buttons)
            Padding(
              padding: const EdgeInsets.all(5),
              child: FilledButton(
                key: ValueKey('home-${type.key}'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(40),
                  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                ),
                onPressed: () => openTefilla(context, type),
                child: Text(label),
              ),
            ),
        ],
      );
}
