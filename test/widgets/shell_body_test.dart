// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/services.dart';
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

  testShell('escape closes a hint first, then what lies on top', (
    tester,
  ) async {
    await show(tester, at: '/beds/info');
    tester
        .element(find.text('Info text'))
        .hints
        .toggle(
          ShellHint(
            text: 'Hint',
            target: tester.element(find.text('Info text')),
          ),
        );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect('${runtime.shell.navigation.uri}', '/beds/info');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect('${runtime.shell.navigation.uri}', '/beds');
  });

  testShell('shows another language at once', (tester) async {
    await show(tester);
    expect(find.text('Garden'), findsOneWidget);
    runtime.shell.languages = ['de'];
    await tester.pumpAndSettle();
    expect(find.text('Garten'), findsOneWidget);
  });
}
