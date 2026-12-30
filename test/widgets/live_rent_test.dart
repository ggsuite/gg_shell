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

  testShell('LiveRent rents slots while it is shown', (tester) async {
    Json? rents = rent(title: 'Live');
    late StateSetter rebuild;
    runtime = await show(tester);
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

  testShell('LiveRent rents a menu and what a search field says', (
    tester,
  ) async {
    var count = 28;
    late StateSetter rebuild;
    runtime = await show(tester);
    runtime.views['start'] = (_, _) => StatefulBuilder(
      builder: (_, setState) {
        rebuild = setState;
        return LiveRent(
          rents: rent(
            menu: [
              ['undo'],
              if (count < 28) ['redo'],
            ],
            search: 'all',
            searchIsPinned: true,
            searchCount: '$count',
          ),
          child: const Text('Welcome'),
        );
      },
    );
    runtime.shell.navigate('/beds');
    await tester.pumpAndSettle();
    runtime.shell.navigate('/');
    await tester.pumpAndSettle();

    Json slots() => ShellReader(runtime.shell).slots;
    expect(slots()['menu'], hasLength(1));
    expect(slots()['search'], containsPair('count', '28'));
    expect(runtime.shell.isSearchPinned, isTrue);

    rebuild(() => count = 3);
    await tester.pumpAndSettle();
    expect(slots()['menu'], hasLength(2));
    expect(slots()['search'], containsPair('count', '3'));

    // The escape key clears the text of a field that stays open
    runtime.query.value = 'rose';
    runtime.shell.escape();
    expect(runtime.query.value, '');
    expect(runtime.shell.isSearching, isTrue);
  });
}
