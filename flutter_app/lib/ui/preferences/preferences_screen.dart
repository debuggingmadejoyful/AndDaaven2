import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/calendar/city_preset.dart';
import '../../data/calendar/israel_mode.dart';
import '../../data/calendar/location_repository.dart';
import '../../data/liturgy/liturgy_engine.dart';
import '../../data/preferences/app_preferences.dart';
import '../../data/preferences/preference_enums.dart';
import '../../data/providers.dart';
import '../../data/tefilla/nusach.dart';
import '../../data/tefilla/tefilla_condition.dart';
import '../components/app_drawer.dart';
import '../components/book_glyph.dart';
import '../components/home_zmanim_picker.dart';
import '../theme/app_theme.dart';
import 'attribution_screen.dart';
import 'preference_widgets.dart';

class PreferencesScreen extends ConsumerWidget {
  const PreferencesScreen({super.key});

  static const String calendarHelp =
      'Zmanim and the Hebrew calendar are calculated on-device from your location.';

  static String themeLabel(AppThemeMode mode) => mode.displayName;

  Future<void> _pickCity(BuildContext context, String currentCityId, ValueChanged<String> onSelected) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CityPickerSheet(selectedCityId: currentCityId),
    );
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    final notifier = ref.read(preferencesProvider.notifier);
    final city = preferences.manualCity;
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: const BrandTopAppBar(title: 'Preferences'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading('Appearance', first: true),
                  PreferenceDropdownRow<AppThemeMode>(
                    key: const ValueKey('pref-theme'),
                    value: themeLabel(preferences.themeMode),
                    options: [for (final mode in AppThemeMode.values) PreferenceOption(mode.displayName, mode)],
                    onSelected: notifier.setThemeMode,
                  ),
                  const PreferenceLabel('Text size'),
                  TextSizeSlider(
                    key: const ValueKey('pref-text-size'),
                    value: preferences.textSize,
                    min: AppPreferences.minTextSize,
                    max: AppPreferences.maxTextSize,
                    hebrewFont: preferences.hebrewFont,
                    onChanged: notifier.setTextSize,
                  ),
                  const PreferenceLabel('Hebrew font'),
                  PreferenceDropdownRow<HebrewFont>(
                    key: const ValueKey('pref-hebrew-font'),
                    value: preferences.hebrewFont.displayName,
                    valueChild: HebrewFontLabel(preferences.hebrewFont, style: context.composeBody()),
                    options: [
                      for (final font in HebrewFont.values)
                        PreferenceOption(font.displayName, font, child: HebrewFontLabel(font)),
                    ],
                    onSelected: notifier.setHebrewFont,
                  ),
                  PreferenceSwitchRow(
                    key: const ValueKey('pref-keep-screen-on'),
                    label: 'Keep screen on while davening',
                    value: preferences.keepScreenOn,
                    onChanged: notifier.setKeepScreenOn,
                  ),
                  const SectionHeading('Tefilla text'),
                  const PreferenceLabel('Nusach'),
                  PreferenceDropdownRow<Nusach>(
                    key: const ValueKey('pref-nusach'),
                    value: preferences.nusach.displayName,
                    options: [for (final nusach in Nusach.values) PreferenceOption(nusach.displayName, nusach)],
                    onSelected: notifier.setNusach,
                  ),
                  if (preferences.nusach == Nusach.edotHamizrach)
                    const HelpText(
                      'English translation is currently included for Ashkenaz and Sefard.',
                      top: 4,
                    ),
                  PreferenceSwitchRow(
                    key: const ValueKey('pref-show-translation'),
                    label: 'Show translation',
                    value: preferences.showTranslation,
                    onChanged: notifier.setShowTranslation,
                  ),
                  const PreferenceLabel('Translation layout'),
                  PreferenceDropdownRow<TranslationLayout>(
                    key: const ValueKey('pref-translation-layout'),
                    value: preferences.translationLayout.displayName,
                    options: [
                      for (final layout in TranslationLayout.values) PreferenceOption(layout.displayName, layout),
                    ],
                    onSelected: notifier.setTranslationLayout,
                  ),
                  PreferenceSwitchRow(
                    key: const ValueKey('pref-show-instructions'),
                    label: 'Show instructions',
                    value: preferences.showInstructions,
                    onChanged: notifier.setShowInstructions,
                  ),
                  if (preferences.showInstructions)
                    PreferenceSwitchRow(
                      key: const ValueKey('pref-instructions-english'),
                      label: 'Instructions in English',
                      value: preferences.showInstructionsInEnglish,
                      onChanged: notifier.setShowInstructionsInEnglish,
                    ),
                  const HelpText(
                    'Instructions are directions such as when to bow or what to add on a fast day. '
                    'English instructions are shown where available, falling back to Hebrew. '
                    'When instructions are hidden, long-press a paragraph to show them.',
                    top: 0,
                  ),
                  const HelpText('All texts are bundled with the app and work fully offline.'),
                  PreferenceLinkRow(
                    key: const ValueKey('pref-attribution'),
                    label: 'Text sources and licences',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const AttributionScreen()),
                    ),
                  ),
                  const SectionHeading('Location & calendar'),
                  const PreferenceLabel('Location'),
                  InkWell(
                    key: const ValueKey('pref-location'),
                    onTap: () => _pickCity(context, preferences.manualCityId, notifier.setManualCityId),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              city?.displayName ?? LocationRepository.deviceLocationDescription,
                              style: context.composeBody(),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, semanticLabel: 'Drop down arrow'),
                        ],
                      ),
                    ),
                  ),
                  const PreferenceLabel('Israel / diaspora liturgy'),
                  PreferenceDropdownRow<IsraelMode>(
                    key: const ValueKey('pref-israel-mode'),
                    value: preferences.israelMode.displayName,
                    options: [for (final mode in IsraelMode.values) PreferenceOption(mode.displayName, mode)],
                    onSelected: notifier.setIsraelMode,
                  ),
                  const PreferenceLabel('Time format'),
                  PreferenceDropdownRow<TimeFormatMode>(
                    key: const ValueKey('pref-time-format'),
                    value: preferences.timeFormat.displayName,
                    options: [for (final mode in TimeFormatMode.values) PreferenceOption(mode.displayName, mode)],
                    onSelected: notifier.setTimeFormat,
                  ),
                  PreferenceSwitchRow(
                    key: const ValueKey('pref-show-home-zmanim'),
                    label: 'Show zmanim on home screen',
                    value: preferences.showHomeZmanim,
                    onChanged: notifier.setShowHomeZmanim,
                  ),
                  if (preferences.showHomeZmanim)
                    InkWell(
                      key: const ValueKey('pref-home-zmanim'),
                      onTap: () => HomeZmanimPickerSheet.show(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('Home screen zmanim', style: context.composeBody()),
                            ),
                            Text(
                              '${preferences.homeZmanim.length} selected',
                              style: context.composeBody(color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  const HelpText(
                    'Zmanim and the sunset rollover of the Hebrew date use this location. '
                    '"Device location" needs the (coarse) location permission; without any location '
                    'the Hebrew date changes at a fixed 18:00 instead of at sunset. $calendarHelp',
                  ),
                  const SectionHeading('Advanced'),
                  PreferenceSwitchRow(
                    key: const ValueKey('pref-smart-insertions'),
                    label: 'Smart insertions',
                    value: preferences.smartInsertions,
                    onChanged: notifier.setSmartInsertions,
                  ),
                  const HelpText(
                    "Shows the day-dependent insertions said today (Ya'aleh V'Yavo, Al HaNissim, rain "
                    'texts, Tachanun…) and hides the ones that are not. The Israel/diaspora setting above '
                    'also affects these rules.',
                    top: 0,
                  ),
                  if (preferences.smartInsertions) ...[
                    const PreferenceLabel('Rain texts'),
                    PreferenceDropdownRow<RainOverride>(
                      key: const ValueKey('pref-rain'),
                      value: preferences.rainOverride.displayName,
                      options: [
                        for (final override in RainOverride.values) PreferenceOption(override.displayName, override),
                      ],
                      onSelected: notifier.setRainOverride,
                    ),
                    const PreferenceLabel('Per-insertion override'),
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
                    const HelpText(
                      '"Always said" shows an insertion every day; "Never said" always hides it. '
                      "Use these if a rule ever disagrees with your community's custom.",
                    ),
                  ],
                  const SectionHeading('Privacy & diagnostics'),
                  PreferenceSwitchRow(
                    key: const ValueKey('pref-analytics'),
                    label: 'Help improve Ner Tefilla',
                    value: preferences.analyticsEnabled,
                    onChanged: notifier.setAnalyticsEnabled,
                  ),
                  const HelpText(
                    'Sends anonymous usage statistics and crash reports via Firebase. '
                    'Prayer texts and zmanim work fully offline regardless of this setting.',
                    top: 0,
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

class _CityPickerSheet extends StatefulWidget {
  const _CityPickerSheet({required this.selectedCityId});

  final String selectedCityId;

  @override
  State<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<_CityPickerSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _query.trim().toLowerCase();
    final showDevice = normalized.isEmpty ||
        LocationRepository.deviceLocationDescription.toLowerCase().contains(normalized);
    final cities = [
      for (final city in CityPreset.values)
        if (normalized.isEmpty || city.displayName.toLowerCase().contains(normalized)) city,
    ];
    final entries = <({String id, String label})>[
      if (showDevice) (id: '', label: LocationRepository.deviceLocationDescription),
      for (final city in cities) (id: city.id, label: city.displayName),
    ];
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: media.size.height * 0.75,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                key: const ValueKey('city-picker-search'),
                controller: _controller,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search cities',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                        ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(
              child: entries.isEmpty
                  ? Center(
                      child: Text(
                        'No matching cities',
                        style: context.composeBody(color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.only(bottom: media.padding.bottom + 16),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final selected = entry.id == widget.selectedCityId;
                        return ListTile(
                          title: Text(entry.label),
                          trailing: selected ? const Icon(Icons.check) : null,
                          selected: selected,
                          onTap: () => Navigator.of(context).pop(entry.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
