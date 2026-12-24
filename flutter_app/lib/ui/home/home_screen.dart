import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/calendar/jewish_date_provider.dart';
import '../../data/calendar/zmanim_calculator.dart';
import '../../data/liturgy/liturgy_summary.dart';
import '../../data/preferences/preference_enums.dart';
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
    final zmanim = ref.watch(zmanimProvider).value;
    final preferences = ref.watch(preferencesProvider);
    final shacharitRuling = ref.watch(rulingProvider(TefillaType.shacharit)).value;
    final minchaRuling = ref.watch(rulingProvider(TefillaType.mincha)).value;
    final now = ref.read(clockProvider)();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final use24Hour = switch (preferences.timeFormat) {
      TimeFormatMode.hour24 => true,
      TimeFormatMode.hour12 => false,
      TimeFormatMode.system => MediaQuery.alwaysUse24HourFormatOf(context),
    };
    final suggested = suggestedTefilla(now, zmanim);
    final badges = day == null ? const <String>[] : liturgicalBadges(day, shacharitRuling, minchaRuling);
    final occasions = day == null ? const <TefillaType>[] : seasonalOccasionTefillot(day);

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
                  if (day != null) ...[
                    Column(
                      children: [
                        HebrewText(day.hebrewDate, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          day.parsha.isEmpty ? day.englishDate : '${day.englishDate} · Parashat ${day.parsha}',
                          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                    if (badges.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final badge in badges)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: scheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                badge,
                                style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSecondaryContainer),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],
                  TefillaButtons(suggested: suggested),
                  if (day != null) ...[
                    const SizedBox(height: 16),
                    _NextZmanSummaryCard(
                      day: day,
                      zmanim: zmanim,
                      now: now,
                      use24Hour: use24Hour,
                    ),
                  ],
                  if (occasions.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      "Today's occasions",
                      style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final type in occasions)
                          FilledButton.tonal(
                            key: ValueKey('home-${type.key}'),
                            style: FilledButton.styleFrom(
                              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                            onPressed: () => openTefilla(context, type),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(type.englishName),
                                const SizedBox(width: 8),
                                HebrewText(type.hebrewName),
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
}

class _NextZmanSummaryCard extends StatelessWidget {
  const _NextZmanSummaryCard({
    required this.day,
    required this.zmanim,
    required this.now,
    required this.use24Hour,
  });

  final LiturgicalDay day;
  final ZmanimTable? zmanim;
  final DateTime now;
  final bool use24Hour;

  String _summaryLabel() {
    final location = day.location;
    if (location == null) return 'Zmanim · Set location';
    final table = zmanim;
    if (table == null) return 'Zmanim · View schedule';
    final idx = ZmanimCalculator.nextZmanIndex(table, now);
    ZmanEntry? nextEntry = idx != null ? table.entries[idx] : null;
    if (nextEntry == null) {
      final tomorrow = ZmanimCalculator.tableForDate(location, table.date.plusDays(1), use24Hour: use24Hour);
      for (final entry in tomorrow.entries) {
        if (entry.time != null) {
          nextEntry = entry;
          break;
        }
      }
    }
    if (nextEntry == null) return 'Zmanim · View schedule';
    final formatted = ZmanimCalculator.formatTime(nextEntry.time, location.timeZone, use24Hour: use24Hour);
    return 'Next zman · ${nextEntry.name} $formatted';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('home-next-zman'),
        onTap: () => openZmanim(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                day.location == null ? Icons.location_off_outlined : Icons.schedule,
                size: 20,
                color: scheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _summaryLabel(),
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class TefillaButtons extends StatelessWidget {
  const TefillaButtons({super.key, this.suggested});

  final TefillaType? suggested;

  static const List<TefillaType> mainTefillot = [
    TefillaType.shacharit,
    TefillaType.mincha,
    TefillaType.maariv,
    TefillaType.berachot,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final type in mainTefillot)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: _TefillaButton(
              type: type,
              suggested: type == suggested,
              theme: theme,
              scheme: scheme,
            ),
          ),
      ],
    );
  }
}

class _TefillaButton extends StatelessWidget {
  const _TefillaButton({
    required this.type,
    required this.suggested,
    required this.theme,
    required this.scheme,
  });

  final TefillaType type;
  final bool suggested;
  final ThemeData theme;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    );
    final child = Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(type.englishName, overflow: TextOverflow.ellipsis),
              ),
              if (suggested) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: scheme.onPrimary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Suggested',
                    style: theme.textTheme.labelSmall?.copyWith(color: scheme.onPrimary),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        HebrewText(type.hebrewName),
      ],
    );
    if (suggested) {
      return FilledButton(
        key: ValueKey('home-${type.key}'),
        style: style,
        onPressed: () => openTefilla(context, type),
        child: child,
      );
    }
    return FilledButton.tonal(
      key: ValueKey('home-${type.key}'),
      style: style,
      onPressed: () => openTefilla(context, type),
      child: child,
    );
  }
}
