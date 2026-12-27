import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

abstract interface class TelemetryService {
  Future<void> setEnabled(bool enabled);

  Future<void> logScreenView(String name);

  Future<void> logEvent(String name, [Map<String, Object>? params]);
}

class NoopTelemetryService implements TelemetryService {
  const NoopTelemetryService();

  @override
  Future<void> setEnabled(bool enabled) async {}

  @override
  Future<void> logScreenView(String name) async {}

  @override
  Future<void> logEvent(String name, [Map<String, Object>? params]) async {}
}

class FirebaseTelemetryService implements TelemetryService {
  FirebaseTelemetryService._(
    this._analytics,
    this._crashlytics,
    this._enabled,
  );

  final FirebaseAnalytics _analytics;
  final FirebaseCrashlytics _crashlytics;
  bool _enabled;

  static Future<TelemetryService> initialize({required bool enabled}) async {
    try {
      await Firebase.initializeApp();
      final analytics = FirebaseAnalytics.instance;
      final crashlytics = FirebaseCrashlytics.instance;
      final service = FirebaseTelemetryService._(
        analytics,
        crashlytics,
        enabled,
      );
      await service.setEnabled(enabled);
      final previousFlutterError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (service._enabled) {
          try {
            crashlytics.recordFlutterFatalError(details);
          } catch (_) {}
        } else {
          previousFlutterError?.call(details);
        }
      };
      final previousPlatformError = PlatformDispatcher.instance.onError;
      PlatformDispatcher.instance.onError = (error, stack) {
        if (service._enabled) {
          try {
            crashlytics.recordError(error, stack, fatal: true);
          } catch (_) {}
          return true;
        }
        return previousPlatformError?.call(error, stack) ?? false;
      };
      return service;
    } catch (_) {
      return const NoopTelemetryService();
    }
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    try {
      await _analytics.setAnalyticsCollectionEnabled(enabled);
    } catch (_) {}
    try {
      await _crashlytics.setCrashlyticsCollectionEnabled(enabled);
    } catch (_) {}
  }

  @override
  Future<void> logScreenView(String name) async {
    if (!_enabled) return;
    try {
      await _analytics.logScreenView(screenName: name);
    } catch (_) {}
  }

  @override
  Future<void> logEvent(String name, [Map<String, Object>? params]) async {
    if (!_enabled) return;
    try {
      await _analytics.logEvent(name: name, parameters: params);
    } catch (_) {}
  }
}
