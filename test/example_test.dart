// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.
import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_shell_core/gg_shell_core.dart';

import '../example/gg_shell_example.dart';
import 'garden.dart' hide PlainLook;

void main() {
  late ShellRuntime runtime;
  String uri() => '${runtime.shell.navigation.uri}';

  // Starts the example and opens a place
  Future<void> start(WidgetTester tester, String at) async {
    runtime = await show(tester, module: const GardenModule(), at: at);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  group('the example', () {
    test('has no mistakes', () {
      final runtime = ShellRuntime(const GardenModule());
      final check = UiCheck(
        runtime.tree,
        actions: runtime.shell.actions.keys.toSet(),
      );
      expect(check.errors, isEmpty);
      expect(missingInLook(runtime, const PlainLook()), isEmpty);
      runtime.dispose();
    });

    testShell('keeps what is changed in a sheet', (tester) async {
      await start(tester, '/beds');
      await tap(tester, 'Tools');
      expect(uri(), '/beds?tools=shed');
      await tap(tester, 'Rake: off');
      await tap(tester, '×');
      expect(uri(), '/beds');
      expect(UiNode(runtime.tree.childByPath('/beds')).values['rake'], isTrue);
    });

    testShell('leads to any step', (tester) async {
      await start(tester, '/plan/season');
      await tap(tester, 'Season');
      expect(find.text('› Plant'), findsOneWidget);
      await tap(tester, '· Check');
      expect(uri(), '/plan/season/check');
    });

    testShell('takes a new plant over into the workflow', (tester) async {
      await start(tester, '/plan/season');
      await tap(tester, 'New plant');
      expect(uri(), '/plan/season/plant?plants=plant');
      await tap(tester, 'Tall: off');
      await tap(tester, '✓');
      expect(uri(), '/plan/season/plant');
      String plant() =>
          runtime.tree.childByPath('/plan').get<String>('#values/plant');
      expect(plant(), 'sunflower');
      runtime.shell.undo();
      expect(plant(), 'rose');
    });
  });
}
