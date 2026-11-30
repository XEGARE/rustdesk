import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart' show SessionID;
import 'package:flutter_hbb/generated_bridge.dart';
import 'package:flutter_hbb/main.dart' show kWindowId;
import 'package:flutter_hbb/models/input_model.dart';
import 'package:flutter_hbb/models/model.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

class _Session extends Fake implements FFI {
  @override
  final String id = 'test-peer';
  @override
  final SessionID sessionId = const Uuid().v4obj();
  @override
  late final FfiModel ffiModel = FfiModel(WeakReference(this));
  @override
  ConnType connType = ConnType.defaultConn;
}

class _Binding extends Fake implements RustdeskImpl {
  final mouseEvents = <Map<String, dynamic>>[];

  @override
  Future<void> sessionSendMouse(
      {required SessionID sessionId, required String msg, dynamic hint}) async {
    mouseEvents.add(jsonDecode(msg) as Map<String, dynamic>);
  }

  @override
  bool mainSetCursorPosition({required int x, required int y, dynamic hint}) =>
      true;

  @override
  bool mainClipCursor({
    required int left,
    required int top,
    required int right,
    required int bottom,
    required bool enable,
    dynamic hint,
  }) =>
      true;
}

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  test('relative mode forwards a left click while the right button is held',
      () async {
    const window = MethodChannel('mixin.one/flutter_multi_window');
    const windowEvents =
        MethodChannel('mixin.one/flutter_multi_window_channel');
    messenger.setMockMethodCallHandler(window,
        (_) async => {'x': 0.0, 'y': 0.0, 'width': 800.0, 'height': 600.0});
    messenger.setMockMethodCallHandler(windowEvents, (_) async => '[]');
    kWindowId = 1;

    final binding = _Binding();
    platformFFI.setBindingForTesting(binding);
    final session = _Session();
    final input = InputModel(WeakReference(session));
    addTearDown(() {
      input.disposeRelativeMouseMode();
      session.ffiModel.dispose();
      kWindowId = null;
      messenger.setMockMethodCallHandler(window, null);
      messenger.setMockMethodCallHandler(windowEvents, null);
    });
    input.updateImageWidgetSize(const Size(800, 600));
    input.relativeMouseMode.value = true;

    const right = kSecondaryMouseButton;
    const mouse = PointerDeviceKind.mouse;
    input.onPointDownImage(const PointerDownEvent(kind: mouse, buttons: right));
    input.onPointMoveImage(const PointerMoveEvent(
        kind: mouse, buttons: right | kPrimaryMouseButton));
    input.onPointMoveImage(const PointerMoveEvent(kind: mouse, buttons: right));
    input.onPointUpImage(const PointerUpEvent(kind: mouse));
    await pumpEventQueue();

    expect(binding.mouseEvents, [
      {'type': 'down', 'buttons': 'right'},
      {'type': 'down', 'buttons': 'left'},
      {'type': 'up', 'buttons': 'left'},
      {'type': 'up', 'buttons': 'right'},
    ]);
  });
}
