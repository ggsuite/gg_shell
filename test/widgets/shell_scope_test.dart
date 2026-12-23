// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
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

  testShell('ShellContext gives access to the shell', (tester) async {
    await show(tester);
    final context = tester.element(find.text('Welcome'));
    expect(context.runtime, same(runtime));
    expect(context.look, const PlainLook());
    expect(context.text({'en': 'Bed', 'de': 'Beet'}), 'Bed');
    expect(context.shellText(ShellText.yes), 'Yes');
    expect(context.hints.hint, isNull);
  });

  testShell('TreeBuilder builds only when what it reads has changed', (
    tester,
  ) async {
    await show(tester, at: '/beds');
    var builds = 0;
    final beds = runtime.tree.childByPath('/beds');
    final entry = OverlayEntry(
      builder: (_) => ShellScope(
        runtime: runtime,
        look: const PlainLook(),
        languages: const ['en'],
        hints: ShellHints(),
        child: TreeBuilder<Object?>(
          read: () => beds.data['x'],
          builder: (_, x) {
            builds++;
            return Text('x is $x');
          },
        ),
      ),
    );
    Overlay.of(tester.element(find.text('Water: 30'))).insert(entry);
    await tester.pumpAndSettle();
    beds.set('./#y', 1, extend: true);
    await tester.pumpAndSettle();
    expect(builds, 1);
    beds.set('./#x', 1, extend: true);
    await tester.pumpAndSettle();
    expect(find.text('x is 1'), findsOneWidget);

    // Somebody may change the tree while widgets are being built
    final changing = OverlayEntry(
      builder: (_) => Builder(
        builder: (_) {
          beds.set('./#x', 2);
          return const SizedBox();
        },
      ),
    );
    Overlay.of(tester.element(find.text('Water: 30'))).insert(changing);
    await tester.pumpAndSettle();
    expect(find.text('x is 2'), findsOneWidget);
    changing
      ..remove()
      ..dispose();
    entry
      ..remove()
      ..dispose();
  });
}
