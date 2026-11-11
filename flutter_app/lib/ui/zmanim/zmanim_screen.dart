import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/calendar/jewish_date_provider.dart';
import '../../data/calendar/zmanim_calculator.dart';
import '../../data/providers.dart';
import '../components/app_drawer.dart';
import '../components/book_glyph.dart';
import '../theme/app_theme.dart';

class ZmanimScreen extends ConsumerWidget {
  const ZmanimScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(liturgicalDayProvider).value;
    final zmanim = ref.watch(zmanimProvider).value;
    final hasPermission = ref.watch(locationPermissionProvider).value ?? false;
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: const BrandTopAppBar(title: 'Zmanim'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: day == null
              ? Text('Loading…', style: context.composeBody())
              : ZmanimContent(day: day, zmanim: zmanim, hasLocationPermission: hasPermission),
        ),
      ),
    );
  }
}

class ZmanimContent extends ConsumerWidget {
  const ZmanimContent({super.key, required this.day, required this.zmanim, required this.hasLocationPermission});

  final LiturgicalDay day;
  final ZmanimTable? zmanim;
  final bool hasLocationPermission;

  Future<void> _requestLocation(WidgetRef ref) async {
    await ref.read(locationRepositoryProvider).requestLocationPermission();
    ref.read(locationRefreshProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final civilDate = zmanim?.civilDate ?? ZmanimCalculator.civilDateLabel(ref.read(clockProvider)(), day.location?.timeZone);
    final entries = zmanim?.entries ?? const <ZmanEntry>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Text(day.hebrewDate, textDirection: TextDirection.rtl, style: text.headlineMedium),
        ),
        Text(day.englishDate, style: text.titleMedium),
        Text(civilDate, style: context.composeBody(color: scheme.onSurfaceVariant)),
        if (day.parsha.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Parashat ${day.parsha}', style: text.titleSmall),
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
                      Row(
                        children: [
                          if (!hasLocationPermission) ...[
                            TextButton(onPressed: () => _requestLocation(ref), child: const Text('Use my location')),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              'Or choose a city in Preferences.',
                              style: text.bodySmall?.copyWith(color: scheme.onSecondaryContainer),
                            ),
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
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.name, style: context.composeBody()),
                        Text(
                          entry.hebrewName,
                          textDirection: TextDirection.rtl,
                          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Text(entry.formattedTime, style: text.titleMedium),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
