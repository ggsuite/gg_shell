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
  group('ShellActivity', () {
    testShell('settles when transitions have ended', (tester) async {
      final runtime = ShellRuntime(const TestGarden());
      final region = Object();
      bool isSettled() => runtime.supply.settled.product;

      runtime.activity.setMoving(region, true);
      expect(isSettled(), isFalse);
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(isSettled(), isFalse);

      runtime.activity.setMoving(region, false);
      await tester.pump();
      await tester.pump();
      expect(isSettled(), isTrue);

      runtime.dispose();
      runtime.activity.setMoving(region, true);
    });

    testShell('waits for nothing in the background', (tester) async {
      final runtime = ShellRuntime(const TestGarden());
      final binding = tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      runtime.shell.navigate('/beds');
      expect(runtime.supply.settled.product, isTrue);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      runtime.dispose();
    });
  });
}
