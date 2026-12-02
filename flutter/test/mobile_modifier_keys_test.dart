import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/generated_bridge.dart';
import 'package:flutter_hbb/mobile/pages/remote_page.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Binding extends Fake implements RustdeskImpl {
  final keys = <({String name, bool tap, String modifiers})>[];

  @override
  bool isDisableAb({dynamic hint}) => true;
  @override
  bool isDisableGroupPanel({dynamic hint}) => true;
  @override
  bool isIncomingOnly({dynamic hint}) => false;
  @override
  bool isOutgoingOnly({dynamic hint}) => false;
  @override
  String mainGetLocalOption({required String key, dynamic hint}) => '';
  @override
  String getLocalFlutterOption({required String k, dynamic hint}) => '';
  @override
  String translate(
          {required String name, required String locale, dynamic hint}) =>
      name;

  @override
  Future<void> sessionInputKey({
    required SessionID sessionId,
    required String name,
    required bool down,
    required bool press,
    required bool alt,
    required bool ctrl,
    required bool shift,
    required bool command,
    dynamic hint,
  }) async => keys.add((
        name: name,
        tap: press && !down,
        modifiers: [
          if (alt) 'Alt',
          if (ctrl) 'Ctrl',
          if (shift) 'Shift',
          if (command) 'Win/Cmd',
        ].join('+'),
      ));
}

void main() {
  testWidgets(
      'long presses send standalone keys and preserve the short-tap chord',
      (tester) async {
    final binding = _Binding();
    isTest = true;
    addTearDown(() => isTest = false);
    platformFFI.setBindingForTesting(binding);
    await initGlobalFFI();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: KeyHelpTools(keyboardIsVisible: true, showGestureHelp: false),
      ),
    ));

    await tester.tap(find.text('Ctrl '));
    await tester.pump();
    expect(binding.keys, isEmpty);
    for (final label in ['Ctrl ', ' Alt ', 'Shift', ' Win ']) {
      await tester.longPress(find.text(label));
    }
    await tester.tap(find.text('Esc'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(binding.keys, [
      for (final key in ['VK_CONTROL', 'VK_MENU', 'VK_SHIFT', 'Meta'])
        (name: key, tap: true, modifiers: ''),
      (name: 'VK_ESCAPE', tap: true, modifiers: 'Ctrl'),
    ]);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));
}
