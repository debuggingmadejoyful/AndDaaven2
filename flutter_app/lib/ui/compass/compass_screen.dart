import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/compass/compass_sensor.dart';
import '../../data/compass/kotel_compass.dart';
import '../../data/providers.dart';
import '../components/app_drawer.dart';
import '../components/book_glyph.dart';
import '../navigation.dart';

class CompassScreen extends ConsumerStatefulWidget {
  const CompassScreen({super.key, this.showBackButton = false});

  final bool showBackButton;

  @override
  ConsumerState<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends ConsumerState<CompassScreen> {
  bool _wasAligned = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locationAsync = ref.watch(locationProvider);
    final location = locationAsync.value;
    final hasPermission = ref.watch(locationPermissionProvider).value ?? false;
    final method = ref.watch(compassMethodProvider);
    final target = ref.watch(kotelTargetProvider);
    final headingAsync = ref.watch(compassHeadingProvider);
    final compassState = headingAsync.hasError
        ? const CompassUnavailable()
        : (headingAsync.value ?? const CompassWaiting());
    final activeReading = compassState is CompassActive ? compassState.reading : null;
    final aligned = target != null &&
        (target.atKotel || (activeReading != null && target.isAligned(activeReading.heading)));

    if (aligned && !_wasAligned && activeReading != null) {
      _wasAligned = true;
      unawaited(HapticFeedback.lightImpact());
    } else if (!aligned) {
      _wasAligned = false;
    }

    final Widget body;
    if (locationAsync.isLoading && location == null) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    } else if (location == null || target == null) {
      body = _NoLocationCard(
        hasPermission: hasPermission,
        onRequestLocation: () async {
          await ref.read(locationRepositoryProvider).requestLocationPermission();
          ref.read(locationRefreshProvider.notifier).refresh();
        },
        onRetryLocation: () => ref.read(locationRefreshProvider.notifier).refresh(),
        onOpenPreferences: () => openPreferences(context),
      );
    } else {
      final bearingDegrees = target.bearing.round() % 360;
      final String headline;
      String? subtitle;
      if (target.atKotel) {
        headline = 'At the Kotel';
      } else if (activeReading != null) {
        if (target.isAligned(activeReading.heading)) {
          headline = 'Facing the Kotel';
        } else {
          final delta = target.relativeAngle(activeReading.heading);
          headline = delta > 0 ? 'Turn right ${delta.round()}°' : 'Turn left ${delta.abs().round()}°';
        }
      } else {
        headline = 'Face $bearingDegrees° ${target.cardinalDirection}';
        subtitle = compassState is CompassUnavailable
            ? 'Compass sensor unavailable. Showing fixed bearing from North.'
            : 'Waiting for compass sensor…';
      }
      final alignedColor = scheme.tertiary;

      body = Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.place_outlined, size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  location.description,
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => openPreferences(context),
                child: const Text('Change'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _CompassDial(
            dialAngleDeg: activeReading == null ? 0.0 : -activeReading.heading,
            pointerAngleDeg: target.atKotel
                ? 0.0
                : (activeReading != null ? target.relativeAngle(activeReading.heading) : target.bearing),
            aligned: aligned,
            isLive: activeReading != null,
            atKotel: target.atKotel,
          ),
          const SizedBox(height: 14),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: aligned ? alignedColor : scheme.onSurface,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          if (activeReading != null && activeReading.needsCalibration) ...[
            const SizedBox(height: 12),
            Card(
              color: scheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Icon(Icons.screen_rotation_alt, color: scheme.onSecondaryContainer, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Move your phone in a figure-8 to calibrate the compass.',
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSecondaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            color: scheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  _StatRow(label: 'Bearing', value: '$bearingDegrees° ${target.cardinalDirection}'),
                  const SizedBox(height: 6),
                  _StatRow(label: 'Distance', value: '${target.formattedDistance} to Kotel'),
                  if (activeReading != null) ...[
                    const SizedBox(height: 6),
                    _StatRow(
                      label: 'North reference',
                      value: activeReading.isTrueNorth ? 'True north' : 'Magnetic north',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<CompassMethod>(
            segments: const [
              ButtonSegment(
                value: CompassMethod.greatCircle,
                label: Text('Great circle'),
              ),
              ButtonSegment(
                value: CompassMethod.rhumbLine,
                label: Text('Rhumb line'),
              ),
            ],
            selected: {method},
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) {
                ref.read(compassMethodProvider.notifier).setMethod(selection.first);
              }
            },
          ),
        ],
      );
    }

    return Scaffold(
      drawer: widget.showBackButton ? null : const AppDrawer(),
      appBar: widget.showBackButton
          ? AppBar(title: const Text('Kotel compass'))
          : const BrandTopAppBar(title: 'Kotel compass'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}

class _NoLocationCard extends StatelessWidget {
  const _NoLocationCard({
    required this.hasPermission,
    required this.onRequestLocation,
    required this.onRetryLocation,
    required this.onOpenPreferences,
  });

  final bool hasPermission;
  final VoidCallback onRequestLocation;
  final VoidCallback onRetryLocation;
  final VoidCallback onOpenPreferences;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.explore_outlined, color: scheme.primary),
                const SizedBox(width: 10),
                Text('Location required', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Set a city or allow device location to calculate the direction and distance to the Kotel.',
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!hasPermission)
                  FilledButton.tonalIcon(
                    onPressed: onRequestLocation,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Use device location'),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: onRetryLocation,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry location'),
                  ),
                OutlinedButton.icon(
                  onPressed: onOpenPreferences,
                  icon: const Icon(Icons.location_city),
                  label: const Text('Choose city in Settings'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _CompassDial extends StatefulWidget {
  const _CompassDial({
    required this.dialAngleDeg,
    required this.pointerAngleDeg,
    required this.aligned,
    required this.isLive,
    required this.atKotel,
  });

  final double dialAngleDeg;
  final double pointerAngleDeg;
  final bool aligned;
  final bool isLive;
  final bool atKotel;

  @override
  State<_CompassDial> createState() => _CompassDialState();
}

class _CompassDialState extends State<_CompassDial> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final CurvedAnimation _animation = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late Tween<double> _dialTween;
  late Tween<double> _pointerTween;

  @override
  void initState() {
    super.initState();
    _dialTween = Tween<double>(begin: widget.dialAngleDeg, end: widget.dialAngleDeg);
    _pointerTween = Tween<double>(begin: widget.pointerAngleDeg, end: widget.pointerAngleDeg);
  }

  @override
  void didUpdateWidget(_CompassDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dialAngleDeg != oldWidget.dialAngleDeg || widget.pointerAngleDeg != oldWidget.pointerAngleDeg) {
      final currentDial = _dialTween.evaluate(_animation);
      final currentPointer = _pointerTween.evaluate(_animation);
      final nextDial = currentDial + shortestAngleDelta(currentDial, widget.dialAngleDeg);
      final nextPointer = currentPointer + shortestAngleDelta(currentPointer, widget.pointerAngleDeg);
      _dialTween = Tween<double>(begin: currentDial, end: nextDial);
      _pointerTween = Tween<double>(begin: currentPointer, end: nextPointer);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.titleSmall;
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) => SizedBox(
        width: 260,
        height: 260,
        child: CustomPaint(
          painter: _CompassDialPainter(
            dialAngleDeg: _dialTween.evaluate(_animation),
            pointerAngleDeg: _pointerTween.evaluate(_animation),
            aligned: widget.aligned,
            isLive: widget.isLive,
            atKotel: widget.atKotel,
            scheme: scheme,
            labelStyle: labelStyle,
          ),
        ),
      ),
    );
  }
}

class _CompassDialPainter extends CustomPainter {
  const _CompassDialPainter({
    required this.dialAngleDeg,
    required this.pointerAngleDeg,
    required this.aligned,
    required this.isLive,
    required this.atKotel,
    required this.scheme,
    required this.labelStyle,
  });

  final double dialAngleDeg;
  final double pointerAngleDeg;
  final bool aligned;
  final bool isLive;
  final bool atKotel;
  final ColorScheme scheme;
  final TextStyle? labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 8;
    final accent = aligned ? scheme.tertiary : scheme.primary;
    final dialRad = dialAngleDeg * math.pi / 180.0;

    final fillPaint = Paint()
      ..color = aligned ? scheme.tertiaryContainer.withValues(alpha: 0.35) : scheme.surfaceContainerLow
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, fillPaint);

    final ringPaint = Paint()
      ..color = aligned ? accent : scheme.outlineVariant
      ..strokeWidth = aligned ? 3.5 : 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, ringPaint);

    for (var deg = 0; deg < 360; deg += 15) {
      final isCardinal = deg % 90 == 0;
      final isIntercardinal = deg % 45 == 0;
      final tickLength = isCardinal ? 12.0 : (isIntercardinal ? 8.0 : 5.0);
      final angle = -math.pi / 2 + deg * math.pi / 180.0 + dialRad;
      final outer = center + Offset(math.cos(angle), math.sin(angle)) * (radius - 2);
      final inner = center + Offset(math.cos(angle), math.sin(angle)) * (radius - 2 - tickLength);
      final tickPaint = Paint()
        ..color = deg == 0
            ? scheme.secondary
            : (isCardinal ? scheme.onSurfaceVariant : scheme.outlineVariant)
        ..strokeWidth = isCardinal ? 2.2 : 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(inner, outer, tickPaint);
    }

    const cardinals = [(0, 'N'), (90, 'E'), (180, 'S'), (270, 'W')];
    for (final (deg, text) in cardinals) {
      final angle = -math.pi / 2 + deg * math.pi / 180.0 + dialRad;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * (radius - 28);
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: (labelStyle ?? const TextStyle(fontSize: 14)).copyWith(
            fontWeight: deg == 0 ? FontWeight.w700 : FontWeight.w600,
            color: deg == 0 ? scheme.secondary : scheme.onSurfaceVariant,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, pos - Offset(painter.width / 2, painter.height / 2));
    }

    if (isLive) {
      final lubberPaint = Paint()
        ..color = aligned ? accent : scheme.onSurfaceVariant
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        center + Offset(0, -radius - 5),
        center + Offset(0, -radius + 5),
        lubberPaint,
      );
    }

    if (atKotel) {
      final haloPaint = Paint()
        ..color = accent.withValues(alpha: 0.2)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, 26, haloPaint);
      final dotPaint = Paint()
        ..color = accent
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, 10, dotPaint);
      return;
    }

    final pointerRad = pointerAngleDeg * math.pi / 180.0;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(pointerRad);

    final tipY = -(radius - 42);
    final tailY = radius * 0.26;

    final arrowPath = Path()
      ..moveTo(0, tipY)
      ..lineTo(13, -10)
      ..lineTo(4, -14)
      ..lineTo(4, tailY)
      ..lineTo(-4, tailY)
      ..lineTo(-4, -14)
      ..lineTo(-13, -10)
      ..close();

    final arrowPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;
    canvas.drawPath(arrowPath, arrowPaint);

    final tailPaint = Paint()
      ..color = scheme.outlineVariant.withValues(alpha: 0.8)
      ..style = PaintingStyle.fill;
    final tailPath = Path()
      ..moveTo(-3.5, 6)
      ..lineTo(3.5, 6)
      ..lineTo(2, tailY)
      ..lineTo(-2, tailY)
      ..close();
    canvas.drawPath(tailPath, tailPaint);

    canvas.restore();

    final pivotFill = Paint()
      ..color = scheme.surface
      ..style = PaintingStyle.fill;
    final pivotStroke = Paint()
      ..color = accent
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, 7, pivotFill);
    canvas.drawCircle(center, 7, pivotStroke);
  }

  @override
  bool shouldRepaint(_CompassDialPainter oldDelegate) =>
      dialAngleDeg != oldDelegate.dialAngleDeg ||
      pointerAngleDeg != oldDelegate.pointerAngleDeg ||
      aligned != oldDelegate.aligned ||
      isLive != oldDelegate.isLive ||
      atKotel != oldDelegate.atKotel ||
      scheme != oldDelegate.scheme ||
      labelStyle != oldDelegate.labelStyle;
}
