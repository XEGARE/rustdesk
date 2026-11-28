import 'package:flutter_hbb/utils/relative_mouse_position.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sends queued movement before ignoring the recenter jump', () {
    final pointer = RelativeMousePosition();
    pointer.moveTo(const Offset(960, 300));
    pointer.recenteredAt(const Offset(500, 300));

    expect(pointer.moveTo(const Offset(963, 301)), const Offset(3, 1));
    expect(pointer.moveTo(const Offset(965, 300)), const Offset(2, -1));
    expect(pointer.moveTo(const Offset(500, 300)), isNull);
    expect(pointer.moveTo(const Offset(503, 302)), const Offset(3, 2));
  });

  test('uses the observed landing position after recentering', () {
    final pointer = RelativeMousePosition();
    pointer.moveTo(const Offset(960, 300));
    pointer.recenteredAt(const Offset(500, 300));

    expect(pointer.moveTo(const Offset(499.5, 301)), isNull);
    expect(pointer.moveTo(const Offset(501.5, 300)), const Offset(2, -1));
  });

  test('ignores recentering after the first queued position', () {
    final pointer = RelativeMousePosition();
    pointer.recenteredAt(const Offset(500, 300));

    expect(pointer.moveTo(const Offset(960, 300)), Offset.zero);
    expect(pointer.moveTo(const Offset(500, 300)), isNull);
    expect(pointer.moveTo(const Offset(503, 302)), const Offset(3, 2));
  });
}
