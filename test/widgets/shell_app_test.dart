// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';

import '../garden.dart';

class _Storage implements ShellStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

class _Loud extends PlainLook {
  const _Loud();

  @override
  Widget buildFrame(BuildContext context, Widget pages) => Column(
    children: [
      const Text('LOUD'),
      Expanded(child: pages),
    ],
  );
}

void main() {
  late ShellRuntime runtime;
  setUp(() => runtime = ShellRuntime(const TestGarden()));

  Future<void> show(WidgetTester tester, {ShellLook? look}) async {
    await tester.pumpWidget(
      ShellApp(
        runtime: runtime,
        look: look ?? const PlainLook(),
        title: 'Garden',
        wrap: (_, screen) => Column(
          children: [
            const Text('Phone'),
            Expanded(child: screen),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('ShellApp', () {
    testShell('shows the shell, and moves with the address', (tester) async {
      await show(tester);
      expect(find.text('Garden'), findsOneWidget);
      expect(find.text('Welcome'), findsOneWidget);
      expect(find.text('Phone'), findsOneWidget);

      await tester.binding.handlePushRoute('/beds');
      await tester.pumpAndSettle();
      expect(find.text('Water: 30'), findsOneWidget);
      expect('${runtime.shell.navigation.uri}', '/beds');
    });

    testShell('starts where it was left', (tester) async {
      final storage = _Storage();
      for (final expected in ['/', '/beds']) {
        final runtime = ShellRuntime(const TestGarden());
        await tester.pumpWidget(
          ShellApp(
            key: ValueKey(expected),
            runtime: runtime,
            look: const PlainLook(),
            storage: storage,
          ),
        );
        await tester.pumpAndSettle();
        expect('${runtime.shell.navigation.uri}', expected);
        runtime.shell.navigate('/beds');
        await tester.pumpAndSettle();
      }
      expect(storage.values.keys, ['position']);
    });

    testShell('takes another look, the position stays', (tester) async {
      await show(tester);
      runtime.shell.navigate('/beds');
      await tester.pumpAndSettle();
      expect(find.text('LOUD'), findsNothing);

      await show(tester, look: const _Loud());
      expect(find.text('LOUD'), findsOneWidget);
      expect(find.text('Water: 30'), findsOneWidget);
    });
  });
}
