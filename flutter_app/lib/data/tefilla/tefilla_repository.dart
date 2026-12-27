import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'nusach.dart';
import 'tefilla.dart';
import 'tefilla_type.dart';

class TefillaLoadException implements Exception {
  const TefillaLoadException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => cause == null ? 'TefillaLoadException: $message' : 'TefillaLoadException: $message ($cause)';
}

class NusachIndexEntry {
  const NusachIndexEntry({required this.nusach, required this.name, required this.tefillot});

  final Nusach nusach;
  final String name;
  final Map<TefillaType, String> tefillot;
}

class TefillaIndex {
  const TefillaIndex(this.entries);

  factory TefillaIndex.fromJson(Map<String, dynamic> json) {
    final entries = <Nusach, NusachIndexEntry>{};
    for (final raw in json['nusachim'] as List<dynamic>? ?? const []) {
      final entry = raw as Map<String, dynamic>;
      final nusach = Nusach.fromId(entry['id'] as String?);
      if (nusach == null) continue;
      final tefillot = <TefillaType, String>{};
      final rawTefillot = entry['tefillot'] as Map<String, dynamic>? ?? const {};
      rawTefillot.forEach((key, value) {
        final type = TefillaType.fromKey(key);
        if (type != null && value is String) tefillot[type] = value;
      });
      entries[nusach] = NusachIndexEntry(
        nusach: nusach,
        name: entry['name'] as String? ?? nusach.displayName,
        tefillot: tefillot,
      );
    }
    return TefillaIndex(entries);
  }

  final Map<Nusach, NusachIndexEntry> entries;

  String? pathFor(Nusach nusach, TefillaType type) => entries[nusach]?.tefillot[type];

  List<TefillaType> typesFor(Nusach nusach) => [
        for (final type in TefillaType.values)
          if (pathFor(nusach, type) != null) type,
      ];
}

class TefillaRepository {
  TefillaRepository({
    AssetBundle? bundle,
    this.basePath = 'assets/texts',
    this.backgroundParseThreshold = 64 * 1024,
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final String basePath;
  final int backgroundParseThreshold;

  Future<TefillaIndex>? _index;
  final Map<String, Future<Tefilla>> _tefillot = {};

  Future<TefillaIndex> index() {
    final cached = _index;
    if (cached != null) return cached;
    final future = _loadIndex();
    _index = future;
    future.then<void>((_) {}, onError: (Object _) {
      if (identical(_index, future)) _index = null;
    });
    return future;
  }

  Future<Tefilla> load(TefillaType type, Nusach nusach) {
    final key = '${nusach.id}/${type.key}';
    final cached = _tefillot[key];
    if (cached != null) return cached;
    final future = _loadTefilla(type, nusach);
    _tefillot[key] = future;
    future.then<void>((_) {}, onError: (Object _) {
      if (identical(_tefillot[key], future)) _tefillot.remove(key);
    });
    return future;
  }

  void clearCache() {
    _index = null;
    _tefillot.clear();
  }

  Future<TefillaIndex> _loadIndex() async {
    final String raw;
    try {
      raw = await _bundle.loadString('$basePath/index.json', cache: false);
    } catch (error) {
      throw TefillaLoadException('Cannot read $basePath/index.json', error);
    }
    try {
      return TefillaIndex.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (error) {
      throw TefillaLoadException('Malformed $basePath/index.json', error);
    }
  }

  Future<Tefilla> _loadTefilla(TefillaType type, Nusach nusach) async {
    final path = (await index()).pathFor(nusach, type);
    if (path == null) {
      throw TefillaLoadException('No ${type.key} text for nusach ${nusach.id}');
    }
    final String raw;
    try {
      raw = await _bundle.loadString('$basePath/$path', cache: false);
    } catch (error) {
      throw TefillaLoadException('Cannot read $basePath/$path', error);
    }
    final request = TefillaParseRequest(raw, type, nusach);
    try {
      if (raw.length >= backgroundParseThreshold) {
        return await compute(parseTefilla, request);
      }
      return parseTefilla(request);
    } catch (error) {
      throw TefillaLoadException('Malformed $basePath/$path', error);
    }
  }
}

class TefillaParseRequest {
  const TefillaParseRequest(this.raw, this.type, this.nusach);

  final String raw;
  final TefillaType type;
  final Nusach nusach;
}

Tefilla parseTefilla(TefillaParseRequest request) => Tefilla.fromJson(
      jsonDecode(request.raw) as Map<String, dynamic>,
      type: request.type,
      nusach: request.nusach,
    );
