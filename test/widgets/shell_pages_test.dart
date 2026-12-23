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

  int water() => runtime.tree.childByPath('/beds').get<int>('#values/water');

  group('a place that shows what is behind it', () {
    // The dialog is drawn at the top. The trigger below it stays free.
    Future<void> tapBehind(WidgetTester tester) async {
      final target = find.text('Dry out', skipOffstage: false);
      await tester.tap(target, warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    testShell('lets a touch through where it is empty', (tester) async {
      await show(
        tester,
        module: const TestGarden(showsBehind: true),
        at: '/beds/info',
      );
      expect(find.text('Info text').hitTestable(), findsOneWidget);
      await tapBehind(tester);
      expect(water(), 0);
    });

    testShell('is not the default', (tester) async {
      await show(tester, at: '/beds/info');
      await tapBehind(tester);
      expect(water(), 30);
    });

    testShell('may be an overlay as well', (tester) async {
      for (final (shows, expected) in [(false, 30), (true, 0)]) {
        await show(
          tester,
          module: TestGarden(overlayShows: shows),
          at: '/beds',
        );
        runtime.shell.navigate('/settings/menu');
        await tester.pumpAndSettle();
        expect(find.text('Settings text'), findsOneWidget);
        await tapBehind(tester);
        expect(water(), expected);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  testShell('RegionOutlet shows the pages of a region', (tester) async {
    await show(tester, at: '/editor');
    final outlet = find.byType(RegionOutlet);
    expect(outlet, findsOneWidget);
    PlacePage page() => tester.widget<PlacePage>(
      find.descendant(of: outlet, matching: find.byType(PlacePage)),
    );
    expect(page().place.key, 'herbs');
    runtime.shell.navigate('/editor/bed/roses');
    await tester.pumpAndSettle();
    expect(page().place.key, 'roses');
  });

  testShell('shows what was found over the pages', (tester) async {
    await show(tester);
    runtime.shell.run('search');
    await tester.pumpAndSettle();
    expect(find.textContaining('Found'), findsNothing);
    runtime.query.value = 'rose';
    await tester.pumpAndSettle();
    expect(find.text('Found rose'), findsOneWidget);

    // A place may read the text itself
    runtime.shell
      ..navigate('/taps')
      ..run('search');
    runtime.query.value = 'well';
    await tester.pumpAndSettle();
    expect(find.textContaining('Found'), findsNothing);
  });
}
