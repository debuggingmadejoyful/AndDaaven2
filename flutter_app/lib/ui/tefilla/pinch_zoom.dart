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
  int? _firstPointer;
  int? _secondPointer;
  double? _startDistance;

  double _spread() => (_pointers[_firstPointer!]! - _pointers[_secondPointer!]!).distance;

  void _down(PointerDownEvent event) {
    _pointers[event.pointer] = event.position;
    if (_startDistance == null && _pointers.length >= 2) {
      final keys = _pointers.keys.take(2).toList();
      final first = keys[0];
      final second = keys[1];
      final spread = (_pointers[first]! - _pointers[second]!).distance;
      if (spread <= 0) return;
      _firstPointer = first;
      _secondPointer = second;
      _startDistance = spread;
      widget.onStart();
    }
  }

  void _move(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.position;
    final start = _startDistance;
    final first = _firstPointer;
    final second = _secondPointer;
    if (start == null || first == null || second == null) return;
    if (event.pointer != first && event.pointer != second) return;
    if (!_pointers.containsKey(first) || !_pointers.containsKey(second)) return;
    widget.onUpdate(_spread() / start);
  }

  void _up(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_startDistance == null) return;
    if (event is PointerCancelEvent) {
      _pointers.clear();
      _firstPointer = null;
      _secondPointer = null;
      _startDistance = null;
      widget.onEnd();
      return;
    }
    final firstActive = _firstPointer != null && _pointers.containsKey(_firstPointer);
    final secondActive = _secondPointer != null && _pointers.containsKey(_secondPointer);
    if (!firstActive && !secondActive) {
      _firstPointer = null;
      _secondPointer = null;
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
