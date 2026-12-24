import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/analytics/telemetry_service.dart';
import 'data/calendar/civil_time.dart';
import 'data/preferences/preferences_repository.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  TimeZones.ensureInitialized();
  final preferences = await PreferencesRepository.load();
  final telemetry = await FirebaseTelemetryService.initialize(
    enabled: preferences.current.analyticsEnabled,
  );
  runApp(
    ProviderScope(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(preferences),
        telemetryServiceProvider.overrideWithValue(telemetry),
      ],
      child: const DaveningApp(),
    ),
  );
}
