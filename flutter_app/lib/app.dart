import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/preferences/preference_enums.dart';
import 'data/providers.dart';
import 'ui/components/onboarding_dialog.dart';
import 'ui/components/status_bar_insets.dart';
import 'ui/home/home_screen.dart';
import 'ui/theme/app_theme.dart';

class DaveningApp extends ConsumerWidget {
  const DaveningApp({super.key, this.navigatorObservers = const []});

  final List<NavigatorObserver> navigatorObservers;

  static ThemeMode themeModeFor(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(availableTefillotProvider, (_, _) {});
    ref.listen(liturgicalDayProvider, (_, _) {});
    ref.listen<bool>(
      preferencesProvider.select((preferences) => preferences.analyticsEnabled),
      (_, next) => unawaited(ref.read(telemetryServiceProvider).setEnabled(next)),
    );
    final mode = ref.watch(preferencesProvider.select((preferences) => preferences.themeMode));
    return MaterialApp(
      title: 'Davening Made Joyful',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeModeFor(mode),
      navigatorObservers: navigatorObservers,
      builder: (context, child) => StatusBarInsets(child: child ?? const SizedBox.shrink()),
      home: const OnboardingGate(child: HomeScreen()),
    );
  }
}
