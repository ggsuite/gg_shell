// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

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

  testShell('takes its reason away when it is removed', (tester) async {
    await show(tester, at: '/beds');
    await tester.tap(find.text('↶'));
    await tester.pumpAndSettle();
    final hints = tester.element(find.text('Water: 30')).hints;
    expect(hints.hint?.text, 'There is nothing to undo here.');

    runtime.shell.navigate('/');
    await tester.pumpAndSettle();
    expect(hints.hint, isNull);
  });

  testShell('is a button for a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, at: '/beds');
    expect(find.semantics.byLabel(RegExp('Undo')), findsOne);
    semantics.dispose();
  });
}
