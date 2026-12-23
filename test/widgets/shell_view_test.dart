// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';

import '../garden.dart';

class _Storage implements ShellStorage {
  _Storage([Map<String, String>? values]) : values = values ?? {};

  final Map<String, String> values;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  Future<void> show(WidgetTester tester, List<ShellView> views) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData.fromView(tester.view),
          child: Row(children: [for (final e in views) Expanded(child: e)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('ShellView', () {
    testShell('several live side by side, each with its position', (
      tester,
    ) async {
      final a = ShellRuntime(const TestGarden());
      final b = ShellRuntime(const TestGarden());
      final heard = <String>[];
      await show(tester, [
        ShellView(
          runtime: a,
          look: const PlainLook(),
          onUriChange: (uri) => heard.add('$uri'),
        ),
        ShellView(runtime: b, look: const PlainLook()),
      ]);
      expect(find.text('Welcome'), findsNWidgets(2));

      a.shell.navigate('/beds');
      await tester.pumpAndSettle();
      expect(find.text('Water: 30'), findsOneWidget);
      expect(find.text('Welcome'), findsOneWidget);
      expect(heard, ['/beds']);

      // It leaves the address of the platform alone
      expect('${b.shell.navigation.uri}', '/');
      await tester.pumpWidget(const SizedBox());
      a.dispose();
      b.dispose();
    });

    testShell('the escape key reaches the one that was touched last', (
      tester,
    ) async {
      final a = ShellRuntime(const TestGarden());
      final b = ShellRuntime(const TestGarden());
      await show(tester, [
        ShellView(runtime: a, look: const PlainLook(), autofocus: true),
        ShellView(runtime: b, look: const PlainLook()),
      ]);
      a.shell.navigate('/settings/menu');
      b.shell.navigate('/settings/menu');
      await tester.pumpAndSettle();
      bool isOpen(ShellRuntime e) =>
          e.shell.navigation.positions.containsKey('settings');

      await tester.tap(find.text('Settings text').last);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect((isOpen(a), isOpen(b)), (true, false));

      await tester.tap(find.text('Settings text'));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(isOpen(a), isFalse);
      await tester.pumpWidget(const SizedBox());
      a.dispose();
      b.dispose();
    });

    testShell('saves its position under its name', (tester) async {
      final storage = _Storage();
      Future<ShellRuntime> start(String name) async {
        final runtime = ShellRuntime(const TestGarden());
        await show(tester, [
          ShellView(
            runtime: runtime,
            look: const PlainLook(),
            name: name,
            storage: storage,
          ),
        ]);
        return runtime;
      }

      final first = await start('left');
      first.shell.navigate('/beds');
      await tester.pumpAndSettle();
      expect(storage.values.keys, ['left.position']);

      // Another runtime at the same place starts where the first one was
      final second = await start('left');
      expect('${second.shell.navigation.uri}', '/beds');
      final third = await start('right');
      expect('${third.shell.navigation.uri}', '/');

      await tester.pumpWidget(const SizedBox());
      for (final runtime in [first, second, third]) {
        runtime.dispose();
      }
    });

    testShell('starts at the beginning when nothing useful is saved', (
      tester,
    ) async {
      for (final saved in ['{"q": []}', '{"__stagedChild": 5}']) {
        final runtime = ShellRuntime(const TestGarden());
        await show(tester, [
          ShellView(
            runtime: runtime,
            look: const PlainLook(),
            storage: _Storage({'shell.position': saved}),
          ),
        ]);
        expect(find.text('Welcome'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        runtime.dispose();
      }
    });

    testShell('forgets what it reads after it is gone', (tester) async {
      final runtime = ShellRuntime(const TestGarden());
      await tester.pumpWidget(
        ShellView(
          runtime: runtime,
          look: const PlainLook(),
          storage: _Storage({'shell.position': '{}'}),
        ),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
      runtime.dispose();
    });
  });
}
