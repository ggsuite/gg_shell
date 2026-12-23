// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';

import '../garden.dart';

void main() {
  late ShellRuntime runtime;

  Future<void> show(
    WidgetTester tester, {
    AppModule module = const TestGarden(),
    String at = '/',
  }) async {
    runtime = ShellRuntime(module);
    await tester.pumpWidget(
      ShellApp(runtime: runtime, look: const PlainLook()),
    );
    runtime.shell.navigate(at);
    await tester.pumpAndSettle();
  }

  testShell('HelpTarget follows the mouse and stays after a tap', (
    tester,
  ) async {
    await show(tester, at: '/beds');
    String? focused() => runtime.shell.focused?.key;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(700, 500));
    await mouse.moveTo(tester.getCenter(find.text('Water: 30')));
    await tester.pumpAndSettle();
    expect(focused(), 'water');
    await mouse.moveTo(const Offset(700, 500));
    await tester.pumpAndSettle();
    expect(focused(), isNull);
    await mouse.removePointer();

    await tester.tap(find.text('A note'));
    await tester.pumpAndSettle();
    expect(focused(), 'note');
  });
}
