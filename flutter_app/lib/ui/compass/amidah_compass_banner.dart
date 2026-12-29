import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/compass/compass_sensor.dart';
import '../../data/providers.dart';
import '../navigation.dart';

class AmidahCompassBanner extends ConsumerWidget {
  const AmidahCompassBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(locationProvider);
    final target = ref.watch(kotelTargetProvider);
    final headingAsync = ref.watch(compassHeadingProvider);
    final compassState = headingAsync.hasError
        ? const CompassUnavailable()
        : (headingAsync.value ?? const CompassWaiting());
    final activeReading = compassState is CompassActive ? compassState.reading : null;
    final isAligned = target != null &&
        (target.atKotel || (activeReading != null && target.isAligned(activeReading.heading)));

    final scheme = Theme.of(context).colorScheme;
    final background = isAligned ? scheme.primaryContainer : scheme.surfaceContainerHigh;
    final foreground = isAligned ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;

    final Widget leading;
    if (target != null && activeReading != null && !target.atKotel) {
      leading = Transform.rotate(
        angle: target.relativeAngle(activeReading.heading) * math.pi / 180.0,
        child: Icon(Icons.navigation, size: 18, color: foreground),
      );
    } else {
      leading = Icon(Icons.explore_outlined, size: 18, color: foreground);
    }

    final String label;
    if (target == null) {
      label = 'Kotel direction · Set location';
    } else if (target.atKotel) {
      label = 'At the Kotel';
    } else if (activeReading != null) {
      final bearing = target.bearing.round() % 360;
      if (target.isAligned(activeReading.heading)) {
        label = 'Facing Kotel · $bearing° ${target.cardinalDirection}';
      } else {
        final delta = target.relativeAngle(activeReading.heading);
        label = 'Kotel · ${delta > 0 ? 'Turn right' : 'Turn left'} ${delta.abs().round()}°';
      }
    } else {
      final bearing = target.bearing.round() % 360;
      label = 'Face $bearing° ${target.cardinalDirection} toward the Kotel';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        key: const ValueKey('amidah-compass-banner'),
        color: background,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => pushCompass(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: foreground,
                          fontWeight: isAligned ? FontWeight.w600 : FontWeight.w500,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 18, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
