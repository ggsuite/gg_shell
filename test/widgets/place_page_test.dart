// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';

import '../garden.dart';
import '../greenhouse.dart';

void main() {
  group('PlacePage', () {
    testShell('shows a place as its app or the look draws it', (tester) async {
      final runtime = await show(tester);
      expect(find.text('Welcome'), findsOneWidget);
      runtime.shell.navigate('/beds');
      await tester.pumpAndSettle();
      expect(find.text('Water: 30'), findsOneWidget);
    });

    testShell('shows the steps of a workflow', (tester) async {
      await showGreenhouse(tester, at: '/plan/setup?setup-steps=all');
      expect(find.byType(ShellStepTarget), findsNWidgets(3));
    });
  });
}
