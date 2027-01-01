import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/calendar/city_preset.dart';
import '../../data/calendar/israel_mode.dart';
import '../../data/calendar/location_repository.dart';
import '../../data/changelog/changelog.dart';
import '../../data/liturgy/liturgy_engine.dart';
import '../../data/preferences/app_preferences.dart';
import '../../data/preferences/preference_enums.dart';
import '../../data/providers.dart';
import '../../data/tefilla/nusach.dart';
import '../components/app_bottom_nav.dart';
import '../components/book_glyph.dart';
import '../components/home_zmanim_picker.dart';
import '../components/whats_new_dialog.dart';
import '../theme/app_theme.dart';
import 'attribution_screen.dart';
import 'davening_overrides_screen.dart';
import 'optional_passages_screen.dart';
import 'preference_widgets.dart';

class PreferencesScreen extends ConsumerWidget {
  const PreferencesScreen({super.key});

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
    final nusach = preferences.nusach;
    final overrideCount =
        preferences.conditionOverrides.length + (preferences.rainOverride == RainOverride.auto ? 0 : 1);
    final overridesSummary = overrideCount == 0 ? 'Automatic' : '$overrideCount custom';
    final hiddenPassagesCount = preferences.hiddenPassagesCountFor(nusach);
    final optionalSummary = hiddenPassagesCount == 0 ? 'All shown' : '$hiddenPassagesCount hidden';

    return Scaffold(
      appBar: const BrandTopAppBar(title: 'Settings'),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading('Tefilla text', first: true),
                  PreferenceCard(
                    children: [
                      PreferenceDropdownRow<Nusach>(
                        key: const ValueKey('pref-nusach'),
                        label: 'Nusach',
                        value: nusach.displayName,
                        options: [for (final n in Nusach.values) PreferenceOption(n.displayName, n)],
                        onSelected: notifier.setNusach,
                      ),
                      PreferenceSwitchRow(
                        key: const ValueKey('pref-show-translation'),
                        label: 'Show translation',
                        value: preferences.showTranslation,
                        onChanged: notifier.setShowTranslation,
                      ),
                      if (preferences.showTranslation)
                        PreferenceDropdownRow<TranslationLayout>(
                          key: const ValueKey('pref-translation-layout'),
                          label: 'Translation layout',
                          value: preferences.translationLayout.displayName,
                          options: [
                            for (final layout in TranslationLayout.values)
                              PreferenceOption(layout.displayName, layout),
                          ],
                          onSelected: notifier.setTranslationLayout,
                        ),
                      PreferenceSwitchRow(
                        key: const ValueKey('pref-show-instructions'),
                        label: 'Show instructions',
                        subtitle: preferences.showInstructions ? null : 'Long-press a paragraph to peek',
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
                      PreferenceSwitchRow(
                        key: const ValueKey('pref-smart-insertions'),
                        label: 'Smart insertions',
                        value: preferences.smartInsertions,
                        onChanged: notifier.setSmartInsertions,
                      ),
                      if (preferences.smartInsertions)
                        PreferenceLinkRow(
                          key: const ValueKey('pref-overrides'),
                          label: nusach.overridesLabel,
                          trailing: overridesSummary,
                          highlighted: overrideCount > 0,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const DaveningOverridesScreen()),
                          ),
                        ),
                      PreferenceLinkRow(
                        key: const ValueKey('pref-optional-passages'),
                        label: 'Hide / show sections',
                        trailing: optionalSummary,
                        highlighted: hiddenPassagesCount > 0,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const OptionalPassagesScreen()),
                        ),
                      ),
                      PreferenceSwitchRow(
                        key: const ValueKey('pref-show-amidah-compass'),
                        label: 'Show Kotel compass in Amidah',
                        value: preferences.showAmidahCompass,
                        onChanged: notifier.setShowAmidahCompass,
                      ),
                    ],
                  ),
                  if (nusach == Nusach.edotHamizrach)
                    const HelpText('English translation is currently included for Ashkenaz and Sefard.'),
                  const SectionHeading('Display'),
                  PreferenceCard(
                    children: [
                      PreferenceDropdownRow<AppThemeMode>(
                        key: const ValueKey('pref-theme'),
                        label: 'Theme',
                        value: themeLabel(preferences.themeMode),
                        options: [for (final mode in AppThemeMode.values) PreferenceOption(mode.displayName, mode)],
                        onSelected: notifier.setThemeMode,
                      ),
                      PreferenceDropdownRow<HebrewFont>(
                        key: const ValueKey('pref-hebrew-font'),
                        label: 'Hebrew font',
                        value: preferences.hebrewFont.displayName,
                        valueChild: HebrewFontLabel(
                          preferences.hebrewFont,
                          style: context.composeBody(
                            fontSize: 14,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        options: [
                          for (final font in HebrewFont.values)
                            PreferenceOption(font.displayName, font, child: HebrewFontLabel(font)),
                        ],
                        onSelected: notifier.setHebrewFont,
                      ),
                      TextSizeSlider(
                        key: const ValueKey('pref-text-size'),
                        value: preferences.textSize,
                        min: AppPreferences.minTextSize,
                        max: AppPreferences.maxTextSize,
                        hebrewFont: preferences.hebrewFont,
                        onChanged: notifier.setTextSize,
                      ),
                      PreferenceSwitchRow(
                        key: const ValueKey('pref-keep-screen-on'),
                        label: nusach.keepScreenOnLabel,
                        value: preferences.keepScreenOn,
                        onChanged: notifier.setKeepScreenOn,
                      ),
                    ],
                  ),
                  const SectionHeading('Zmanim & location'),
                  PreferenceCard(
                    children: [
                      PreferenceLinkRow(
                        key: const ValueKey('pref-location'),
                        label: 'Location',
                        trailing: city?.displayName ?? LocationRepository.deviceLocationDescription,
                        onTap: () => _pickCity(context, preferences.manualCityId, notifier.setManualCityId),
                      ),
                      PreferenceDropdownRow<IsraelMode>(
                        key: const ValueKey('pref-israel-mode'),
                        label: 'Israel / Diaspora',
                        value: preferences.israelMode.displayName,
                        options: [for (final mode in IsraelMode.values) PreferenceOption(mode.displayName, mode)],
                        onSelected: notifier.setIsraelMode,
                      ),
                      PreferenceDropdownRow<TimeFormatMode>(
                        key: const ValueKey('pref-time-format'),
                        label: 'Time format',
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
                        PreferenceLinkRow(
                          key: const ValueKey('pref-home-zmanim'),
                          label: 'Home screen zmanim',
                          trailing: '${preferences.homeZmanim.length} selected',
                          onTap: () => HomeZmanimPickerSheet.show(context),
                        ),
                    ],
                  ),
                  const SectionHeading('About & privacy'),
                  PreferenceCard(
                    children: [
                      PreferenceSwitchRow(
                        key: const ValueKey('pref-analytics'),
                        label: 'Help improve Ner Tefilla',
                        subtitle: 'Anonymous usage and crash reports. Works offline either way.',
                        value: preferences.analyticsEnabled,
                        onChanged: notifier.setAnalyticsEnabled,
                      ),
                      PreferenceLinkRow(
                        key: const ValueKey('pref-whats-new'),
                        label: "What's new",
                        trailing: 'v$currentChangelogLabel',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const ChangelogScreen()),
                        ),
                      ),
                      PreferenceLinkRow(
                        key: const ValueKey('pref-attribution'),
                        label: 'Text sources and licences',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const AttributionScreen()),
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
