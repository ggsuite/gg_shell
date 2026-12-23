// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gg_json/gg_json.dart';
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

  testShell('LiveRent rents slots while it is shown', (tester) async {
    Json? rents = rent(title: 'Live');
    late StateSetter rebuild;
    await show(tester);
    runtime.views['start'] = (_, _) => StatefulBuilder(
      builder: (_, setState) {
        rebuild = setState;
        return LiveRent(rents: rents, child: const Text('Welcome'));
      },
    );
    runtime.shell.navigate('/beds');
    await tester.pumpAndSettle();
    runtime.shell.navigate('/');
    await tester.pumpAndSettle();
    expect(find.text('Live'), findsOneWidget);

    rebuild(() => rents = rent(title: 'Other'));
    await tester.pumpAndSettle();
    expect(find.text('Other'), findsOneWidget);

    rebuild(() => rents = null);
    await tester.pumpAndSettle();
    expect(find.text('Garden'), findsOneWidget);

    rebuild(() => rents = rent(title: 'Live'));
    await tester.pumpAndSettle();
    runtime.shell.navigate('/beds');
    await tester.pumpAndSettle();
    expect(UiNode(runtime.tree).live['rents'], isNull);
  });
}
