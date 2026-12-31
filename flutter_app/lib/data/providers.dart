import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analytics/telemetry_service.dart';
import 'calendar/davening_location.dart';
import 'calendar/israel_mode.dart';
import 'calendar/jewish_date_provider.dart';
import 'calendar/kosher_support.dart';
import 'calendar/location_repository.dart';
import 'calendar/zmanim_calculator.dart';
import 'compass/compass_sensor.dart';
import 'compass/kotel_compass.dart';
import 'liturgy/liturgy_engine.dart';
import 'liturgy/visible_tefilla.dart';
import 'preferences/app_preferences.dart';
import 'preferences/preference_enums.dart';
import 'preferences/preferences_repository.dart';
import 'preferences/tefilla_place.dart';
import 'tefilla/nusach.dart';
import 'tefilla/tefilla.dart';
import 'tefilla/tefilla_condition.dart';
import 'tefilla/tefilla_repository.dart';
import 'tefilla/tefilla_type.dart';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) => throw UnimplementedError('Override preferencesRepositoryProvider with PreferencesRepository.load()'),
);

final tefillaRepositoryProvider = Provider<TefillaRepository>((ref) => TefillaRepository());

final locationRepositoryProvider = Provider<LocationRepository>((ref) => const LocationRepository());

final jewishDateProviderProvider = Provider<JewishDateProvider>(
  (ref) => JewishDateProvider(clock: ref.watch(clockProvider)),
);

final telemetryServiceProvider = Provider<TelemetryService>((ref) => const NoopTelemetryService());

class PreferencesNotifier extends Notifier<AppPreferences> {
  PreferencesRepository get _repository => ref.read(preferencesRepositoryProvider);

  @override
  AppPreferences build() {
    final repository = ref.watch(preferencesRepositoryProvider);
    final subscription = repository.changes.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return repository.current;
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _repository.setThemeMode(mode);
    state = _repository.current;
  }

  Future<void> setTextSize(double size) async {
    await _repository.setTextSize(size);
    state = _repository.current;
  }

  Future<void> setHebrewFont(HebrewFont font) async {
    await _repository.setHebrewFont(font);
    state = _repository.current;
  }

  Future<void> setNusach(Nusach nusach) async {
    await _repository.setNusach(nusach);
    state = _repository.current;
  }

  Future<void> setShowTranslation(bool show) async {
    await _repository.setShowTranslation(show);
    state = _repository.current;
  }

  Future<void> setTranslationLayout(TranslationLayout layout) async {
    await _repository.setTranslationLayout(layout);
    state = _repository.current;
  }

  Future<void> setShowInstructions(bool show) async {
    await _repository.setShowInstructions(show);
    state = _repository.current;
  }

  Future<void> setShowInstructionsInEnglish(bool show) async {
    await _repository.setShowInstructionsInEnglish(show);
    state = _repository.current;
  }

  Future<void> setOnboardingDone() async {
    await _repository.setOnboardingDone();
    state = _repository.current;
  }

  Future<void> setManualCityId(String cityId) async {
    await _repository.setManualCityId(cityId);
    state = _repository.current;
  }

  Future<void> setIsraelMode(IsraelMode mode) async {
    await _repository.setIsraelMode(mode);
    state = _repository.current;
  }

  Future<void> setSmartInsertions(bool enabled) async {
    await _repository.setSmartInsertions(enabled);
    state = _repository.current;
  }

  Future<void> setRainOverride(RainOverride override) async {
    await _repository.setRainOverride(override);
    state = _repository.current;
  }

  Future<void> setConditionOverride(TefillaCondition condition, ConditionOverride override) async {
    await _repository.setConditionOverride(condition, override);
    state = _repository.current;
  }

  Future<void> setKeepScreenOn(bool enabled) async {
    await _repository.setKeepScreenOn(enabled);
    state = _repository.current;
  }

  Future<void> setAnalyticsEnabled(bool enabled) async {
    await _repository.setAnalyticsEnabled(enabled);
    state = _repository.current;
  }

  Future<void> setTimeFormat(TimeFormatMode mode) async {
    await _repository.setTimeFormat(mode);
    state = _repository.current;
  }

  Future<void> setShowHomeZmanim(bool show) async {
    await _repository.setShowHomeZmanim(show);
    state = _repository.current;
  }

  Future<void> setHomeZmanim(Iterable<Zman> zmanim) async {
    await _repository.setHomeZmanim(zmanim);
    state = _repository.current;
  }

  Future<void> setShowAmidahCompass(bool show) async {
    await _repository.setShowAmidahCompass(show);
    state = _repository.current;
  }

  Future<void> setLastSeenChangelogVersion(int version) async {
    await _repository.setLastSeenChangelogVersion(version);
    state = _repository.current;
  }

  Future<void> setSectionHidden(String groupId, bool hidden) async {
    await _repository.setSectionHidden(groupId, hidden);
    state = _repository.current;
  }

  Future<void> setSubSectionHidden({
    required String parentGroupId,
    required String subSectionId,
    required Iterable<String> allSubSectionIds,
    required bool hidden,
  }) async {
    await _repository.setSubSectionHidden(
      parentGroupId: parentGroupId,
      subSectionId: subSectionId,
      allSubSectionIds: allSubSectionIds,
      hidden: hidden,
    );
    state = _repository.current;
  }

  Future<void> setShowHiddenSectionStubs(bool show) async {
    await _repository.setShowHiddenSectionStubs(show);
    state = _repository.current;
  }

  Future<void> resetHiddenSections() async {
    await _repository.resetHiddenSections();
    state = _repository.current;
  }
}

final preferencesProvider = NotifierProvider<PreferencesNotifier, AppPreferences>(PreferencesNotifier.new);

final hebrewFontProvider = Provider<HebrewFont>(
  (ref) => ref.watch(preferencesProvider.select((preferences) => preferences.hebrewFont)),
);

final liturgySettingsProvider = Provider<LiturgySettings>(
  (ref) => ref.watch(preferencesProvider.select((preferences) => preferences.liturgySettings)),
);

class LocationRefreshNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void refresh() => state++;
}

final locationRefreshProvider = NotifierProvider<LocationRefreshNotifier, int>(LocationRefreshNotifier.new);

final locationProvider = FutureProvider<DaveningLocation?>((ref) {
  ref.watch(locationRefreshProvider);
  final cityId = ref.watch(preferencesProvider.select((preferences) => preferences.manualCityId));
  return ref.watch(locationRepositoryProvider).resolve(cityId);
});

final locationPermissionProvider = FutureProvider<bool>((ref) {
  ref.watch(locationRefreshProvider);
  return ref.watch(locationRepositoryProvider).hasLocationPermission();
});

final liturgicalDayProvider = StreamProvider<LiturgicalDay>((ref) async* {
  final mode = ref.watch(preferencesProvider.select((preferences) => preferences.israelMode));
  final dates = ref.watch(jewishDateProviderProvider);
  final location = await ref.watch(locationProvider.future);
  yield* dates.watch(location, mode);
});

final zmanimProvider = FutureProvider<ZmanimTable?>((ref) async {
  final day = await ref.watch(liturgicalDayProvider.future);
  final location = day.location;
  if (location == null) return null;
  return ZmanimCalculator.tableFor(location, ref.read(clockProvider)());
});

final tefillaIndexProvider = FutureProvider<TefillaIndex>((ref) => ref.watch(tefillaRepositoryProvider).index());

final availableTefillotProvider = FutureProvider<List<TefillaType>>((ref) async {
  final nusach = ref.watch(preferencesProvider.select((preferences) => preferences.nusach));
  final index = await ref.watch(tefillaIndexProvider.future);
  return index.typesFor(nusach);
});

final tefillaProvider = FutureProvider.family<Tefilla, TefillaType>((ref, type) {
  final nusach = ref.watch(preferencesProvider.select((preferences) => preferences.nusach));
  return ref.watch(tefillaRepositoryProvider).load(type, nusach);
});

final rulingProvider = FutureProvider.family<LiturgyRuling?, TefillaType>((ref, type) async {
  final settings = ref.watch(liturgySettingsProvider);
  if (!settings.enabled) return null;
  final nusach = ref.watch(preferencesProvider.select((preferences) => preferences.nusach));
  final day = await ref.watch(liturgicalDayProvider.future);
  return LiturgyEngine.evaluateDay(
    type,
    day,
    settings,
    nusach: nusach,
    inJerusalem: day.inIsrael && isJerusalemLocation(day.location),
  );
});

final visibleTefillaProvider = FutureProvider.family<VisibleTefilla, TefillaType>((ref, type) async {
  final tefilla = await ref.watch(tefillaProvider(type).future);
  final ruling = await ref.watch(rulingProvider(type).future);
  return buildVisibleTefilla(tefilla, ruling);
});

class TefillaScrollMemoryNotifier extends Notifier<Map<TefillaType, TefillaScrollAnchor>> {
  @override
  Map<TefillaType, TefillaScrollAnchor> build() {
    final repository = ref.watch(preferencesRepositoryProvider);
    final now = ref.read(clockProvider)();
    return repository.readScrollPositions(now);
  }

  TefillaScrollAnchor? positionFor(TefillaType type) {
    final saved = state[type];
    if (saved == null) return null;
    if (!saved.isFreshAt(ref.read(clockProvider)())) return null;
    return saved;
  }

  void save(TefillaType type, int order, {double top = 0}) {
    final now = ref.read(clockProvider)();
    final clampedTop = top > 0 ? 0.0 : top;
    final nextAnchor = TefillaScrollAnchor(
      order: order,
      top: clampedTop,
      updatedAtMs: now.millisecondsSinceEpoch,
    );
    final existing = state[type];
    if (existing != null &&
        existing.order == nextAnchor.order &&
        (existing.top - nextAnchor.top).abs() < 1.0 &&
        (nextAnchor.updatedAtMs - existing.updatedAtMs) < 5000) {
      return;
    }
    final next = Map<TefillaType, TefillaScrollAnchor>.of(state)..[type] = nextAnchor;
    state = Map.unmodifiable(next);
    unawaited(ref.read(preferencesRepositoryProvider).saveScrollPositions(state));
  }

  void clear(TefillaType type) {
    if (!state.containsKey(type)) return;
    final next = Map<TefillaType, TefillaScrollAnchor>.of(state)..remove(type);
    state = Map.unmodifiable(next);
    unawaited(ref.read(preferencesRepositoryProvider).saveScrollPositions(state));
  }
}

final tefillaScrollMemoryProvider =
    NotifierProvider<TefillaScrollMemoryNotifier, Map<TefillaType, TefillaScrollAnchor>>(
  TefillaScrollMemoryNotifier.new,
);

final compassSourceProvider = Provider<CompassSensorSource>((ref) => const MethodChannelCompassSource());

class CompassMethodNotifier extends Notifier<CompassMethod> {
  @override
  CompassMethod build() => CompassMethod.greatCircle;

  void setMethod(CompassMethod method) => state = method;
}

final compassMethodProvider = NotifierProvider<CompassMethodNotifier, CompassMethod>(CompassMethodNotifier.new);

final kotelTargetProvider = Provider<KotelTarget?>((ref) {
  final location = ref.watch(locationProvider).value;
  if (location == null) return null;
  final method = ref.watch(compassMethodProvider);
  return computeKotelDirection(location.latitude, location.longitude, method: method);
});

final compassHeadingProvider = StreamProvider.autoDispose<CompassState>((ref) async* {
  final coords = ref.watch(
    locationProvider.select((async) {
      final loc = async.value;
      return loc == null ? null : (loc.latitude, loc.longitude);
    }),
  );
  final source = ref.watch(compassSourceProvider);
  yield* source.watch(latitude: coords?.$1, longitude: coords?.$2);
});
