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
  Future<void> cmLoginRes(
      {required int connId, required bool res, dynamic hint}) async {}

  @override
  String translate(
          {required String name, required String locale, dynamic hint}) =>
      name;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'confirmed connections hide to the tray and approval requests restore the window',
      () async {
    isTest = true;
    desktopType = DesktopType.cm;
    platformFFI.setBindingForTesting(_Binding());
    await initGlobalFFI();

    var minimized = false;
    var visible = false;
    var trayAvailable = true;
    var closed = false;
    const window = MethodChannel('window_manager');
    const screen = MethodChannel('screen_retriever');
    const host = MethodChannel('org.rustdesk.rustdesk/host');
    final messenger = binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(window, (call) async {
      switch (call.method) {
        case 'isMinimized':
          return minimized;
        case 'isVisible':
          return visible;
        case 'isFullScreen':
        case 'isMaximized':
          return false;
        case 'getOpacity':
          return 1.0;
        case 'close':
          closed = true;
        case 'minimize':
          minimized = true;
        case 'show':
          visible = true;
          minimized = false;
        case 'restore':
          minimized = false;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(host, (call) async {
      switch (call.method) {
        case 'hideConnectionManagerToTray':
          if (trayAvailable) visible = false;
          return trayAvailable;
        case 'restoreConnectionManagerWithoutTray':
          if (!trayAvailable) {
            visible = true;
            minimized = true;
          }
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
      messenger.setMockMethodCallHandler(host, null);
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
    expect(visible, isFalse);

    connect(2, authorized: false);
    await Future<void>.delayed(Duration.zero);
    expect(visible, isTrue);
    expect(minimized, isFalse);

    connect(2, authorized: true);
    await Future<void>.delayed(Duration.zero);
    expect(visible, isFalse);
    expect(closed, isFalse);

    trayAvailable = false;
    await showCmWindow();
    expect(visible, isTrue);
    expect(minimized, isTrue);

    connect(3, authorized: false);
    await Future<void>.delayed(Duration.zero);
    expect(minimized, isFalse);

    final serverModel = gFFI.serverModel;
    serverModel.sendLoginResponse(serverModel.clients.last, true);
    await Future<void>.delayed(Duration.zero);
    expect(visible, isTrue);
    expect(minimized, isTrue);
  }, skip: !isWindows);
}
