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
import '../theme/app_theme.dart';
import 'attribution_screen.dart';
import 'preference_widgets.dart';

class PreferencesScreen extends ConsumerWidget {
  const PreferencesScreen({super.key});

  static const String kosherAttribution =
      'Zmanim and Hebrew calendar powered by the kosher_dart package (LGPL 2.1), '
      'a Dart port of the KosherJava zmanim library (kosherjava.com).';

  static String themeLabel(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => 'System/Auto',
        AppThemeMode.light => 'Light mode',
        AppThemeMode.dark => 'Dark mode',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    final notifier = ref.read(preferencesProvider.notifier);
    final city = preferences.manualCity;
    return Scaffold(
      drawer: const AppDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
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
              const SectionHeading('Tefilla text'),
              const PreferenceLabel('Nusach'),
              PreferenceDropdownRow<Nusach>(
                key: const ValueKey('pref-nusach'),
                value: preferences.nusach.displayName,
                options: [for (final nusach in Nusach.values) PreferenceOption(nusach.displayName, nusach)],
                onSelected: notifier.setNusach,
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
              const HelpText(
                'Instructions are directions such as when to bow or what to add on a fast day. '
                'When they are hidden, long-press a paragraph to show its instructions.',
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
              PreferenceDropdownRow<String>(
                key: const ValueKey('pref-location'),
                value: city?.displayName ?? LocationRepository.deviceLocationDescription,
                options: [
                  const PreferenceOption(LocationRepository.deviceLocationDescription, ''),
                  for (final preset in CityPreset.values) PreferenceOption(preset.displayName, preset.id),
                ],
                onSelected: notifier.setManualCityId,
              ),
              const PreferenceLabel('Israel / diaspora liturgy'),
              PreferenceDropdownRow<IsraelMode>(
                key: const ValueKey('pref-israel-mode'),
                value: preferences.israelMode.displayName,
                options: [for (final mode in IsraelMode.values) PreferenceOption(mode.displayName, mode)],
                onSelected: notifier.setIsraelMode,
              ),
              const HelpText(
                'Zmanim and the sunset rollover of the Hebrew date use this location. '
                '"Device location" needs the (coarse) location permission; without any location '
                'the Hebrew date changes at a fixed 18:00 instead of at sunset. $kosherAttribution',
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
            ],
          ),
        ),
      ),
    );
  }
}
