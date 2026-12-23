// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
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

  testShell('ShellIcon takes the app first, then the look', (tester) async {
    await show(tester);
    final entry = OverlayEntry(
      builder: (_) => ShellScope(
        runtime: runtime,
        look: const PlainLook(),
        languages: const ['en'],
        hints: ShellHints(),
        child: const Column(
          children: [
            ShellIcon('taps.tap'),
            ShellIcon('check'),
            ShellIcon('unknown', size: 10),
          ],
        ),
      ),
    );
    Overlay.of(tester.element(find.text('Welcome'))).insert(entry);
    await tester.pumpAndSettle();
    for (final text in ['tap icon', '✓', 'unknown']) {
      expect(find.text(text), findsOneWidget);
    }
    entry
      ..remove()
      ..dispose();
  });
}
