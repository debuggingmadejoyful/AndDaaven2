import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../data/preferences/preference_enums.dart';
import '../theme/hebrew_typeface.dart';

class ScrollSectionLabel {
  const ScrollSectionLabel({required this.groupTitle, this.subTitle});

  final String groupTitle;
  final String? subTitle;

  String get combined => subTitle == null || subTitle!.isEmpty || subTitle == groupTitle
      ? groupTitle
      : '$groupTitle · $subTitle';

  @override
  bool operator ==(Object other) =>
      other is ScrollSectionLabel && other.groupTitle == groupTitle && other.subTitle == subTitle;

  @override
  int get hashCode => Object.hash(groupTitle, subTitle);
}

class TefillaFastScroller extends StatefulWidget {
  const TefillaFastScroller({
    super.key,
    required this.child,
    required this.scrollController,
    required this.sectionLabel,
    required this.hebrewFont,
    required this.onScrubFraction,
    required this.onScrubEnd,
  });

  final Widget child;
  final ScrollController scrollController;
  final ValueNotifier<ScrollSectionLabel?> sectionLabel;
  final HebrewFont hebrewFont;
  final ValueChanged<double> onScrubFraction;
  final VoidCallback onScrubEnd;

  @override
  State<TefillaFastScroller> createState() => _TefillaFastScrollerState();
}

class _TefillaFastScrollerState extends State<TefillaFastScroller> {
  static const double _thumbHeight = 48;
  static const double _thumbHitWidth = 32;
  static const double _verticalPadding = 12;
  static const double _fastSpeedThreshold = 1500;
  static const double _fastTravelThreshold = 650;
  static const double _sustainedTravelThreshold = 1600;
  static const Duration _bubbleHideDelay = Duration(milliseconds: 450);
  static const Duration _thumbHideDelay = Duration(milliseconds: 1200);

  bool _visible = false;
  bool _dragging = false;
  bool _showBubble = false;
  double _fraction = 0;
  double _gestureTravel = 0;
  Duration? _lastUpdateStamp;
  Timer? _bubbleHideTimer;
  Timer? _thumbHideTimer;

  @override
  void dispose() {
    _bubbleHideTimer?.cancel();
    _thumbHideTimer?.cancel();
    super.dispose();
  }

  void _cancelTimers() {
    _bubbleHideTimer?.cancel();
    _thumbHideTimer?.cancel();
  }

  void _scheduleHide() {
    _bubbleHideTimer?.cancel();
    _bubbleHideTimer = Timer(_bubbleHideDelay, () {
      if (!mounted || _dragging) return;
      if (_showBubble) setState(() => _showBubble = false);
    });
    _thumbHideTimer?.cancel();
    _thumbHideTimer = Timer(_thumbHideDelay, () {
      if (!mounted || _dragging) return;
      setState(() {
        _visible = false;
        _showBubble = false;
        _gestureTravel = 0;
      });
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_dragging) return false;
    final metrics = notification.metrics;
    if (metrics.axis != Axis.vertical || metrics.maxScrollExtent <= 120) return false;

    final nextFraction = (metrics.pixels / metrics.maxScrollExtent).clamp(0.0, 1.0);
    if (notification is ScrollStartNotification) {
      _gestureTravel = 0;
      _lastUpdateStamp = SchedulerBinding.instance.currentSystemFrameTimeStamp;
      if (_visible) {
        _cancelTimers();
        if ((_fraction - nextFraction).abs() > 0.002) {
          setState(() => _fraction = nextFraction);
        }
      } else {
        _fraction = nextFraction;
      }
    } else if (notification is ScrollUpdateNotification) {
      final delta = (notification.scrollDelta ?? 0).abs();
      _gestureTravel += delta;
      final nowStamp = SchedulerBinding.instance.currentSystemFrameTimeStamp;
      final elapsedUs = _lastUpdateStamp == null ? 16000 : (nowStamp - _lastUpdateStamp!).inMicroseconds;
      _lastUpdateStamp = nowStamp;
      final dtSeconds = (elapsedUs > 0 ? elapsedUs : 16000) / 1000000.0;
      final speed = delta / dtSeconds;
      final fastTrigger = (speed >= _fastSpeedThreshold && _gestureTravel >= _fastTravelThreshold) ||
          _gestureTravel >= _sustainedTravelThreshold;

      if (_visible || fastTrigger) {
        _cancelTimers();
        final shouldShowBubble = _showBubble || fastTrigger;
        if (!_visible || shouldShowBubble != _showBubble || (_fraction - nextFraction).abs() > 0.002) {
          setState(() {
            _visible = true;
            _showBubble = shouldShowBubble;
            _fraction = nextFraction;
          });
        }
        _scheduleHide();
      } else {
        _fraction = nextFraction;
      }
    } else if (notification is ScrollEndNotification) {
      _lastUpdateStamp = null;
      if (_visible) {
        if ((_fraction - nextFraction).abs() > 0.002) {
          setState(() => _fraction = nextFraction);
        }
        _scheduleHide();
      } else {
        _gestureTravel = 0;
        _fraction = nextFraction;
      }
    }
    return false;
  }

  double _fractionForOffset(double dy, double viewportHeight) {
    final trackHeight = (viewportHeight - _verticalPadding * 2 - _thumbHeight).clamp(1.0, double.infinity);
    return ((dy - _verticalPadding - _thumbHeight / 2) / trackHeight).clamp(0.0, 1.0);
  }

  void _onDragStart(DragStartDetails details, double viewportHeight) {
    if (!_visible || !widget.scrollController.hasClients) return;
    if (widget.scrollController.position.maxScrollExtent <= 120) return;
    _cancelTimers();
    final nextFraction = _fractionForOffset(details.localPosition.dy, viewportHeight);
    setState(() {
      _dragging = true;
      _visible = true;
      _showBubble = true;
      _fraction = nextFraction;
    });
    widget.onScrubFraction(nextFraction);
  }

  void _onDragUpdate(DragUpdateDetails details, double viewportHeight) {
    if (!_dragging) return;
    final nextFraction = _fractionForOffset(details.localPosition.dy, viewportHeight);
    if ((nextFraction - _fraction).abs() >= 0.001) {
      setState(() => _fraction = nextFraction);
      widget.onScrubFraction(nextFraction);
    }
  }

  void _onDragEnd() {
    if (!_dragging) return;
    setState(() => _dragging = false);
    widget.onScrubEnd();
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportHeight = constraints.maxHeight;
        final trackHeight = (viewportHeight - _verticalPadding * 2 - _thumbHeight).clamp(1.0, double.infinity);
        final thumbTop = _verticalPadding + _fraction * trackHeight;
        final bubbleTop =
            (thumbTop - 4).clamp(_verticalPadding, (viewportHeight - 64).clamp(_verticalPadding, double.infinity));

        return Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _handleScrollNotification,
              child: widget.child,
            ),
            Positioned(
              top: bubbleTop,
              right: 36,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  key: const ValueKey('fast-scroll-bubble-opacity'),
                  opacity: _visible && _showBubble ? 1 : 0,
                  duration: const Duration(milliseconds: 160),
                  child: ValueListenableBuilder<ScrollSectionLabel?>(
                    valueListenable: widget.sectionLabel,
                    builder: (context, label, _) {
                      if (label == null) return const SizedBox.shrink();
                      final hasSub = label.subTitle != null &&
                          label.subTitle!.isNotEmpty &&
                          label.subTitle != label.groupTitle;
                      return Material(
                        key: const ValueKey('fast-scroll-bubble'),
                        color: scheme.primary,
                        elevation: 4,
                        shadowColor: scheme.shadow.withValues(alpha: 0.28),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(18),
                          bottomLeft: Radius.circular(18),
                          topRight: Radius.circular(18),
                          bottomRight: Radius.circular(4),
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  label.groupTitle,
                                  textDirection: TextDirection.rtl,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: widget.hebrewFont.labelStyle(
                                    theme.textTheme.titleSmall!.copyWith(
                                      color: scheme.onPrimary,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                ),
                                if (hasSub)
                                  Text(
                                    label.subTitle!,
                                    textDirection: TextDirection.rtl,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: widget.hebrewFont.labelStyle(
                                      theme.textTheme.bodySmall!.copyWith(
                                        color: scheme.onPrimary.withValues(alpha: 0.85),
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: _thumbHitWidth,
              child: IgnorePointer(
                ignoring: !_visible,
                child: GestureDetector(
                  key: const ValueKey('fast-scroll-track'),
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragStart: (details) => _onDragStart(details, viewportHeight),
                  onVerticalDragUpdate: (details) => _onDragUpdate(details, viewportHeight),
                  onVerticalDragEnd: (_) => _onDragEnd(),
                  onVerticalDragCancel: _onDragEnd,
                  child: AnimatedOpacity(
                    key: const ValueKey('fast-scroll-thumb-opacity'),
                    opacity: _visible ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Stack(
                      children: [
                        Positioned(
                          top: thumbTop,
                          right: 4,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            width: _dragging ? 10 : 6,
                            height: _thumbHeight,
                            decoration: BoxDecoration(
                              color: _dragging ? scheme.primary : scheme.primary.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
