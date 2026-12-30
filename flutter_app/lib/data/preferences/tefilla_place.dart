import 'dart:convert';

import '../tefilla/tefilla_type.dart';

const Duration tefillaPlaceTimeout = Duration(hours: 2);

class TefillaScrollAnchor {
  const TefillaScrollAnchor({
    required this.order,
    this.top = 0,
    required this.updatedAtMs,
  });

  final int order;
  final double top;
  final int updatedAtMs;

  bool isFreshAt(DateTime now) {
    final elapsedMs = now.millisecondsSinceEpoch - updatedAtMs;
    return elapsedMs >= 0 && elapsedMs <= tefillaPlaceTimeout.inMilliseconds;
  }

  Map<String, Object> toJson() => {
        'o': order,
        't': top,
        'ts': updatedAtMs,
      };

  static TefillaScrollAnchor? fromJson(Object? value) {
    if (value is! Map) return null;
    final order = value['o'];
    final top = value['t'];
    final ts = value['ts'];
    if (order is! int || ts is! int) return null;
    final parsedTop = top is num ? top.toDouble() : 0.0;
    return TefillaScrollAnchor(
      order: order,
      top: parsedTop > 0 ? 0.0 : parsedTop,
      updatedAtMs: ts,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TefillaScrollAnchor &&
          order == other.order &&
          top == other.top &&
          updatedAtMs == other.updatedAtMs;

  @override
  int get hashCode => Object.hash(order, top, updatedAtMs);
}

String encodeActiveTefilla(TefillaType type, DateTime now) =>
    '${type.key}|${now.millisecondsSinceEpoch}';

TefillaType? decodeActiveTefilla(String? encoded, DateTime now) {
  if (encoded == null || encoded.isEmpty) return null;
  final separator = encoded.indexOf('|');
  if (separator <= 0) return null;
  final type = TefillaType.fromKey(encoded.substring(0, separator));
  final ts = int.tryParse(encoded.substring(separator + 1));
  if (type == null || ts == null) return null;
  final elapsedMs = now.millisecondsSinceEpoch - ts;
  if (elapsedMs < 0 || elapsedMs > tefillaPlaceTimeout.inMilliseconds) return null;
  return type;
}

String encodeScrollPositions(Map<TefillaType, TefillaScrollAnchor> positions) => jsonEncode({
      for (final entry in positions.entries) entry.key.key: entry.value.toJson(),
    });

Map<TefillaType, TefillaScrollAnchor> decodeScrollPositions(String? encoded, DateTime now) {
  if (encoded == null || encoded.isEmpty) return const {};
  try {
    final decoded = jsonDecode(encoded);
    if (decoded is! Map) return const {};
    final result = <TefillaType, TefillaScrollAnchor>{};
    for (final entry in decoded.entries) {
      final key = entry.key;
      if (key is! String) continue;
      final type = TefillaType.fromKey(key);
      final anchor = TefillaScrollAnchor.fromJson(entry.value);
      if (type == null || anchor == null || !anchor.isFreshAt(now)) continue;
      result[type] = anchor;
    }
    return Map.unmodifiable(result);
  } catch (_) {
    return const {};
  }
}
