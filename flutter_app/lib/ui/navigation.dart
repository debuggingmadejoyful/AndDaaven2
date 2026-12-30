import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../data/tefilla/tefilla_type.dart';
import 'compass/compass_screen.dart';
import 'preferences/preferences_screen.dart';
import 'tefilla/tefilla_screen.dart';
import 'zmanim/zmanim_screen.dart';

abstract final class Destinations {
  static const String home = '/';
  static const String tefilla = '/tefilla';
  static const String zmanim = '/zmanim';
  static const String compass = '/compass';
  static const String preferences = '/preferences';
}

typedef TefillaScreenBuilder = Widget Function(TefillaType type);

Widget buildTefillaScreen(TefillaType type) => TefillaScreen(type: type);

final tefillaScreenBuilderProvider = Provider<TefillaScreenBuilder>((ref) => buildTefillaScreen);

class CurrentDestination {
  const CurrentDestination(this.name, [this.tefilla]);

  factory CurrentDestination.of(BuildContext context) {
    final settings = ModalRoute.of(context)?.settings;
    final name = settings?.name ?? Destinations.home;
    final arguments = settings?.arguments;
    return CurrentDestination(name, arguments is TefillaType ? arguments : null);
  }

  final String name;
  final TefillaType? tefilla;

  bool get isHome => name == Destinations.home;

  bool isTefilla(TefillaType type) => name == Destinations.tefilla && tefilla == type;
}

void _logScreenView(BuildContext context, String name) {
  unawaited(ProviderScope.containerOf(context, listen: false).read(telemetryServiceProvider).logScreenView(name));
}

void _setActiveTefilla(BuildContext context, TefillaType? type) {
  final container = ProviderScope.containerOf(context, listen: false);
  final now = container.read(clockProvider)();
  unawaited(container.read(preferencesRepositoryProvider).setActiveTefilla(type, now));
}

void _replaceAboveHome(BuildContext context, Route<void> route) {
  Navigator.of(context).pushAndRemoveUntil(route, (existing) => existing.isFirst);
}

void openHome(BuildContext context) {
  _logScreenView(context, 'home');
  _setActiveTefilla(context, null);
  Navigator.of(context).popUntil((route) => route.isFirst);
}

void openTefilla(BuildContext context, TefillaType type) {
  _logScreenView(context, 'tefilla_${type.key.toLowerCase()}');
  _setActiveTefilla(context, type);
  final builder = ProviderScope.containerOf(context, listen: false).read(tefillaScreenBuilderProvider);
  _replaceAboveHome(
    context,
    MaterialPageRoute<void>(
      settings: RouteSettings(name: Destinations.tefilla, arguments: type),
      builder: (_) => builder(type),
    ),
  );
}

void openZmanim(BuildContext context) {
  _logScreenView(context, 'zmanim');
  _setActiveTefilla(context, null);
  _replaceAboveHome(
    context,
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: Destinations.zmanim),
      builder: (_) => const ZmanimScreen(),
    ),
  );
}

void openCompass(BuildContext context) {
  _logScreenView(context, 'compass');
  _setActiveTefilla(context, null);
  _replaceAboveHome(
    context,
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: Destinations.compass),
      builder: (_) => const CompassScreen(),
    ),
  );
}

void pushCompass(BuildContext context) {
  _logScreenView(context, 'compass');
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: Destinations.compass),
      builder: (_) => const CompassScreen(showBackButton: true),
    ),
  );
}

void openPreferences(BuildContext context) {
  _logScreenView(context, 'preferences');
  _setActiveTefilla(context, null);
  _replaceAboveHome(
    context,
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: Destinations.preferences),
      builder: (_) => const PreferencesScreen(),
    ),
  );
}
