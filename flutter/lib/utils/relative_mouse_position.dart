import 'dart:ui';

class RelativeMousePosition {
  Offset? _position;
  Offset? _recenterTarget;

  Offset? get position => _position;

  void recenteredAt(Offset target) {
    _recenterTarget = target == _position ? null : target;
  }

  Offset? moveTo(Offset position) {
    final previous = _position;
    _position = position;
    final target = _recenterTarget;
    // Moves already queued at the old position can arrive before the warp.
    if (target != null &&
        (position == target ||
            (previous != null &&
                (position - target).distanceSquared <=
                    (position - previous).distanceSquared))) {
      _recenterTarget = null;
      return null;
    }
    return previous == null ? Offset.zero : position - previous;
  }

  void reset() {
    _position = null;
    _recenterTarget = null;
  }
}
