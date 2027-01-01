import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/calendar/civil_time.dart';
import '../../data/calendar/hebrew_calendar.dart';
import '../../data/calendar/jewish_date_provider.dart';
import '../../data/calendar/kosher_support.dart';
import '../../data/calendar/zmanim_calculator.dart';
import '../../data/preferences/preference_enums.dart';
import '../../data/providers.dart';
import '../components/app_bottom_nav.dart';
import '../components/book_glyph.dart';
import '../components/hebrew_text.dart';
import '../navigation.dart';
import '../theme/app_theme.dart';

class ZmanimScreen extends ConsumerStatefulWidget {
  const ZmanimScreen({super.key});

  @override
  ConsumerState<ZmanimScreen> createState() => _ZmanimScreenState();
}

class _ZmanimScreenState extends ConsumerState<ZmanimScreen> {
  int _dayOffset = 0;

  @override
  Widget build(BuildContext context) {
    final day = ref.watch(liturgicalDayProvider).value;
    final hasPermission = ref.watch(locationPermissionProvider).value ?? false;
    final preferences = ref.watch(preferencesProvider);
    final use24Hour = switch (preferences.timeFormat) {
      TimeFormatMode.hour24 => true,
      TimeFormatMode.hour12 => false,
      TimeFormatMode.system => MediaQuery.alwaysUse24HourFormatOf(context),
    };
    final now = ref.read(clockProvider)();
    final selectedCivilDate = day == null ? null : civilDateAt(now, day.location?.timeZone).plusDays(_dayOffset);
    final table = (day?.location != null && selectedCivilDate != null)
        ? ZmanimCalculator.tableForDate(day!.location!, selectedCivilDate, use24Hour: use24Hour)
        : null;
    final nextIndex = (_dayOffset == 0 && table != null) ? ZmanimCalculator.nextZmanIndex(table, now) : null;

    return Scaffold(
      appBar: const BrandTopAppBar(title: 'Zmanim'),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: day == null || selectedCivilDate == null
                  ? Text('Loading…', style: context.composeBody())
                  : ZmanimContent(
                      day: day,
                      zmanim: table,
                      selectedCivilDate: selectedCivilDate,
                      dayOffset: _dayOffset,
                      nextZmanIndex: nextIndex,
                      hasLocationPermission: hasPermission,
                      onPreviousDay: () => setState(() => _dayOffset--),
                      onNextDay: () => setState(() => _dayOffset++),
                      onResetToday: () => setState(() => _dayOffset = 0),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class ZmanimContent extends ConsumerWidget {
  const ZmanimContent({
    super.key,
    required this.day,
    required this.zmanim,
    required this.selectedCivilDate,
    required this.dayOffset,
    required this.nextZmanIndex,
    required this.hasLocationPermission,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onResetToday,
  });

  final LiturgicalDay day;
  final ZmanimTable? zmanim;
  final CivilDate selectedCivilDate;
  final int dayOffset;
  final int? nextZmanIndex;
  final bool hasLocationPermission;
  final VoidCallback onPreviousDay;
  final VoidCallback onNextDay;
  final VoidCallback onResetToday;

  Future<void> _requestLocation(WidgetRef ref) async {
    await ref.read(locationRepositoryProvider).requestLocationPermission();
    ref.read(locationRefreshProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final civilDate = zmanim?.civilDate ?? ZmanimCalculator.formatCivilDate(selectedCivilDate);
    final entries = zmanim?.entries ?? const <ZmanEntry>[];
    final String hebrewDate;
    final String englishDate;
    final String parsha;
    if (dayOffset == 0) {
      hebrewDate = day.hebrewDate;
      englishDate = day.englishDate;
      parsha = day.parsha;
    } else {
      final jc = jewishCalendarFor(selectedCivilDate, inIsrael: day.inIsrael);
      hebrewDate = JewishDateProvider.formatHebrewDate(jc);
      englishDate = JewishDateProvider.formatEnglishDate(jc);
      parsha = HebrewDateFormatter().formatParsha(
        JewishDateProvider.upcomingShabbat(selectedCivilDate, day.inIsrael),
      );
    }
    final cardButtonStyle = TextButton.styleFrom(foregroundColor: scheme.onSecondaryContainer);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: HebrewText(hebrewDate, style: text.headlineMedium),
        ),
        Text(englishDate, style: text.titleMedium),
        const SizedBox(height: 6),
        Row(
          children: [
            IconButton(
              tooltip: 'Previous day',
              onPressed: onPreviousDay,
              icon: const Icon(Icons.chevron_left),
              visualDensity: VisualDensity.compact,
            ),
            Expanded(
              child: Text(
                civilDate,
                style: context.composeBody(color: scheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: 'Next day',
              onPressed: onNextDay,
              icon: const Icon(Icons.chevron_right),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        if (dayOffset != 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Center(
              child: ActionChip(
                label: const Text('Today'),
                onPressed: onResetToday,
              ),
            ),
          ),
        if (parsha.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Parashat $parsha', style: text.titleSmall),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${day.location?.description ?? 'No location'} · ${day.inIsrael ? 'Israel' : 'Diaspora'}',
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        if (day.location == null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Card(
              color: scheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: scheme.onSecondaryContainer),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Without a location, zmanim can't be shown and the Hebrew date changes at a fixed 18:00 instead of at sunset.",
                        style: text.bodyMedium?.copyWith(color: scheme.onSecondaryContainer),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (!hasLocationPermission)
                            TextButton(
                              style: cardButtonStyle,
                              onPressed: () => _requestLocation(ref),
                              child: const Text('Use my location'),
                            )
                          else
                            TextButton(
                              style: cardButtonStyle,
                              onPressed: () => ref.read(locationRefreshProvider.notifier).refresh(),
                              child: const Text('Retry location'),
                            ),
                          TextButton(
                            style: cardButtonStyle,
                            onPressed: () => openPreferences(context),
                            child: const Text('Choose a city'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (entries.isNotEmpty) ...[
          const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider()),
          for (var i = 0; i < entries.length; i++)
            _ZmanRow(
              entry: entries[i],
              highlighted: i == nextZmanIndex,
            ),
        ],
      ],
    );
  }
}

class _ZmanRow extends StatelessWidget {
  const _ZmanRow({required this.entry, required this.highlighted});

  final ZmanEntry entry;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: highlighted
          ? BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(8),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.name, style: context.composeBody()),
                HebrewText(
                  entry.hebrewName,
                  style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Text(
            entry.formattedTime,
            style: highlighted
                ? text.titleMedium?.copyWith(fontWeight: FontWeight.bold)
                : text.titleMedium,
          ),
        ],
      ),
    );
  }
}
