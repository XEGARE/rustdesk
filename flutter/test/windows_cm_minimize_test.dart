import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/generated_bridge.dart';
import 'package:flutter_hbb/main.dart' show showCmWindow;
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_test/flutter_test.dart' hide isWindows;

class _Binding extends Fake implements RustdeskImpl {
  @override
  bool isDisableAb({dynamic hint}) => true;

  @override
  bool isDisableGroupPanel({dynamic hint}) => true;

  @override
  bool isIncomingOnly({dynamic hint}) => false;

  @override
  bool isOutgoingOnly({dynamic hint}) => false;

  @override
  String getLocalFlutterOption({required String k, dynamic hint}) => '';

  @override
  String mainGetLocalOption({required String key, dynamic hint}) => '';

  @override
  bool mainHideDock({dynamic hint}) => true;

  @override
  String translate(
          {required String name, required String locale, dynamic hint}) =>
      name;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'confirmed connections minimize and approval requests restore the window',
      () async {
    isTest = true;
    desktopType = DesktopType.cm;
    platformFFI.setBindingForTesting(_Binding());
    await initGlobalFFI();

    var minimized = false;
    const window = MethodChannel('window_manager');
    const screen = MethodChannel('screen_retriever');
    final messenger = binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(window, (call) async {
      switch (call.method) {
        case 'isMinimized':
          return minimized;
        case 'isVisible':
          return true;
        case 'isFullScreen':
        case 'isMaximized':
          return false;
        case 'getOpacity':
          return 1.0;
        case 'minimize':
          minimized = true;
        case 'show':
        case 'restore':
          minimized = false;
      }
      return null;
    });
    const display = {
      'id': 1,
      'size': {'width': 1920.0, 'height': 1080.0},
      'visiblePosition': {'x': 0.0, 'y': 0.0},
      'visibleSize': {'width': 1920.0, 'height': 1040.0},
    };
    messenger.setMockMethodCallHandler(screen, (call) async {
      return switch (call.method) {
        'getPrimaryDisplay' => display,
        'getAllDisplays' => {
            'displays': [display]
          },
        _ => {'x': 0.0, 'y': 0.0},
      };
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(window, null);
      messenger.setMockMethodCallHandler(screen, null);
      desktopType = null;
      isTest = false;
    });

    void connect(int id, {required bool authorized}) {
      final client = Client(
          id, authorized, false, false, 'Peer $id', '$id', true, true, true);
      gFFI.serverModel.addConnection({'client': jsonEncode(client)});
    }

    connect(1, authorized: true);
    await showCmWindow(isStartup: true);
    expect(minimized, isTrue);

    connect(2, authorized: false);
    await Future<void>.delayed(Duration.zero);
    expect(minimized, isFalse);

    connect(2, authorized: true);
    await Future<void>.delayed(Duration.zero);
    expect(minimized, isTrue);
  }, skip: !isWindows);
}
