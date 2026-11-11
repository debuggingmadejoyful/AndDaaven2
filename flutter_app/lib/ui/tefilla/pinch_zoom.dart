import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class PinchLockScrollPhysics extends ScrollPhysics {
  const PinchLockScrollPhysics({required this.locked, super.parent});

  final ValueListenable<bool> locked;

  @override
  PinchLockScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      PinchLockScrollPhysics(locked: locked, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      locked.value ? 0 : super.applyPhysicsToUserOffset(position, offset);

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (locked.value && !position.outOfRange) return null;
    return super.createBallisticSimulation(position, locked.value ? 0 : velocity);
  }
}

class PinchZoomListener extends StatefulWidget {
  const PinchZoomListener({
    super.key,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.child,
  });

  final VoidCallback onStart;
  final ValueChanged<double> onUpdate;
  final VoidCallback onEnd;
  final Widget child;

  @override
  State<PinchZoomListener> createState() => _PinchZoomListenerState();
}

class _PinchZoomListenerState extends State<PinchZoomListener> {
  final Map<int, Offset> _pointers = {};
  double? _startDistance;

  double _spread() {
    final positions = _pointers.values.take(2).toList();
    return (positions[0] - positions[1]).distance;
  }

  void _down(PointerDownEvent event) {
    _pointers[event.pointer] = event.position;
    if (_pointers.length == 2 && _startDistance == null) {
      final spread = _spread();
      if (spread <= 0) return;
      _startDistance = spread;
      widget.onStart();
    }
  }

  void _move(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.position;
    final start = _startDistance;
    if (start == null || _pointers.length < 2) return;
    widget.onUpdate(_spread() / start);
  }

  void _up(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.length < 2 && _startDistance != null) {
      _startDistance = null;
      widget.onEnd();
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: widget.child,
      );
}
