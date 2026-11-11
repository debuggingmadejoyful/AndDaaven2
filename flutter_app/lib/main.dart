import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/calendar/civil_time.dart';
import 'data/preferences/preferences_repository.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  TimeZones.ensureInitialized();
  final preferences = await PreferencesRepository.load();
  runApp(
    ProviderScope(
      overrides: [preferencesRepositoryProvider.overrideWithValue(preferences)],
      child: const DaveningApp(),
    ),
  );
}
