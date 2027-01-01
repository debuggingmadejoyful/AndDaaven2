import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/calendar/jewish_date_provider.dart';
import '../../data/calendar/zmanim_calculator.dart';
import '../../data/liturgy/liturgy_summary.dart';
import '../../data/preferences/preference_enums.dart';
import '../../data/providers.dart';
import '../../data/tefilla/tefilla_type.dart';
import '../components/app_bottom_nav.dart';
import '../components/book_glyph.dart';
import '../components/hebrew_text.dart';
import '../components/home_zmanim_picker.dart';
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
    final available = ref.watch(availableTefillotProvider).value ?? const <TefillaType>[];
    const primaryTypes = {
      TefillaType.shacharit,
      TefillaType.mincha,
      TefillaType.maariv,
      TefillaType.berachot,
    };
    final otherPrayers = [
      for (final type in available)
        if (!primaryTypes.contains(type) && !occasions.contains(type)) type,
    ];

    return Scaffold(
      appBar: const BrandTopAppBar(title: 'Ner Tefilla', showLogo: true),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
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
                  if (day != null && preferences.showHomeZmanim) ...[
                    const SizedBox(height: 16),
                    _HomeZmanimCard(
                      day: day,
                      zmanim: zmanim,
                      selectedZmanim: preferences.homeZmanim,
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
                  if (otherPrayers.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Other prayers',
                      style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final type in otherPrayers)
                          FilledButton.tonal(
                            key: ValueKey('home-${type.key}'),
                            style: FilledButton.styleFrom(
                              backgroundColor: scheme.surfaceContainer,
                              foregroundColor: scheme.onSurface,
                              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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

class _HomeZmanimCard extends StatelessWidget {
  const _HomeZmanimCard({
    required this.day,
    required this.zmanim,
    required this.selectedZmanim,
    required this.now,
    required this.use24Hour,
  });

  final LiturgicalDay day;
  final ZmanimTable? zmanim;
  final List<Zman> selectedZmanim;
  final DateTime now;
  final bool use24Hour;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final location = day.location;
    final table = zmanim;

    if (location == null || table == null) {
      return Card(
        color: scheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('home-zmanim-card'),
          onTap: () => openZmanim(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  location == null ? Icons.location_off_outlined : Icons.schedule,
                  size: 20,
                  color: scheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    location == null ? 'Zmanim · Set location' : 'Zmanim · View schedule',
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

    final byZman = {for (final entry in table.entries) entry.zman: entry};
    final visibleEntries = [
      for (final zman in selectedZmanim)
        if (byZman[zman] != null) byZman[zman]!,
    ];
    Zman? nextZman;
    for (final entry in visibleEntries) {
      if (entry.time != null && entry.time!.isAfter(now)) {
        nextZman = entry.zman;
        break;
      }
    }

    return Card(
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  key: const ValueKey('home-zmanim-card'),
                  onTap: () => openZmanim(context),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Row(
                      children: [
                        Icon(Icons.schedule, size: 18, color: scheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Zmanim · ${location.description}',
                            style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurface),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(Icons.chevron_right, size: 18, color: scheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('home-zmanim-customize'),
                tooltip: 'Choose home zmanim',
                icon: Icon(Icons.tune, size: 18, color: scheme.onSurfaceVariant),
                onPressed: () => HomeZmanimPickerSheet.show(context),
              ),
            ],
          ),
          const Divider(height: 1),
          InkWell(
            onTap: () => openZmanim(context),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: [
                  for (var i = 0; i < visibleEntries.length; i += 2) ...[
                    if (i > 0) const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _ZmanTile(
                            entry: visibleEntries[i],
                            formattedTime: ZmanimCalculator.formatTime(
                              visibleEntries[i].time,
                              location.timeZone,
                              use24Hour: use24Hour,
                            ),
                            highlighted: visibleEntries[i].zman == nextZman,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: i + 1 < visibleEntries.length
                              ? _ZmanTile(
                                  entry: visibleEntries[i + 1],
                                  formattedTime: ZmanimCalculator.formatTime(
                                    visibleEntries[i + 1].time,
                                    location.timeZone,
                                    use24Hour: use24Hour,
                                  ),
                                  highlighted: visibleEntries[i + 1].zman == nextZman,
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZmanTile extends StatelessWidget {
  const _ZmanTile({
    required this.entry,
    required this.formattedTime,
    required this.highlighted,
  });

  final ZmanEntry entry;
  final String formattedTime;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final labelColor = highlighted ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final timeColor = highlighted ? scheme.onPrimaryContainer : scheme.onSurface;
    return Container(
      key: ValueKey('home-zman-${entry.zman.key}'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: highlighted ? scheme.primaryContainer : scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              entry.zman.shortName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: labelColor,
                fontWeight: highlighted ? FontWeight.w600 : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            formattedTime,
            style: theme.textTheme.bodySmall?.copyWith(
              color: timeColor,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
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
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final type in mainTefillot)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: _TefillaButton(
                type: type,
                suggested: type == suggested,
              ),
            ),
        ],
      );
}

class _TefillaButton extends StatelessWidget {
  const _TefillaButton({
    required this.type,
    required this.suggested,
  });

  final TefillaType type;
  final bool suggested;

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
          child: Text(type.englishName, overflow: TextOverflow.ellipsis),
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
