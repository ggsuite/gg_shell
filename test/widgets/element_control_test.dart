// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_shell_core/gg_shell_core.dart';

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

  testShell('ElementControl draws with the look or the app', (tester) async {
    await show(tester, at: '/beds');
    expect(find.text('A note'), findsOneWidget);
    await tester.tap(find.text('Water: 30'));
    await tester.pumpAndSettle();
    expect(find.text('Water: 40'), findsOneWidget);

    await tester.tap(find.text('Color is null'));
    await tester.pumpAndSettle();
    expect(find.text('Color is blue'), findsOneWidget);
  });

  testShell('ElementControl names a kind nobody can draw', (tester) async {
    await show(tester, at: '/beds');
    runtime.tree.childByPath('/beds').addChildren([
      Ui.textField('t', label: 'T', value: '#t'),
    ]);
    runtime.shell.navigate('/');
    await tester.pumpAndSettle();
    runtime.shell.navigate('/beds');
    await tester.pumpAndSettle();
    expect(find.text('⚠ text'), findsOneWidget);
  });

  testShell('ElementAction runs its action or says why not', (tester) async {
    await show(tester, at: '/beds');
    await tester.tap(find.text('Dry out'));
    await tester.pumpAndSettle();
    expect(find.text('Water: 0'), findsOneWidget);

    await tester.tap(find.text('Dry out'));
    await tester.pumpAndSettle();
    final hints = tester.element(find.text('Dry out')).hints;
    expect(hints.hint?.text, 'It is dry already');

    // A reason that does not hold anymore goes away
    runtime.shell.undo();
    await tester.pumpAndSettle();
    expect(hints.hint, isNull);
  });
}
