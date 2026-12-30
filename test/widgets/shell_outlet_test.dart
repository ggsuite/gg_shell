// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gg_router/gg_router.dart';
import 'package:gg_shell/gg_shell.dart';

import '../garden.dart';
import '../greenhouse.dart';

void main() {
  late ShellRuntime runtime;

  int water() => runtime.tree.childByPath('/beds').get<int>('#values/water');
  String uri() => '${runtime.shell.navigation.uri}';
  Finder page(String path, {bool skipOffstage = true}) =>
      find.byWidgetPredicate(
        (widget) => widget is PlacePage && widget.place.path == path,
        description: 'page $path',
        skipOffstage: skipOffstage,
      );
  const box = '/beds/area/tools/box';

  // Opens or closes something, and starts the move
  Future<void> begin(WidgetTester tester, void Function() run) async {
    run();
    await tester.pump();
    await tester.pump();
  }

  group('ShellOutlet', () {
    testShell('moves a sheet from below within its region', (tester) async {
      runtime = await showGreenhouse(tester, at: '/beds');
      final area = tester.getRect(page('/beds/area/overview'));
      expect(area.left, 400);

      await begin(tester, () => runtime.shell.navigate(box));
      expect(tester.getRect(page(box)).top, area.bottom);
      await tester.pump(const Duration(milliseconds: 170));
      expect(tester.getRect(page(box)).top, inInclusiveRange(1, area.bottom));
      expect(tester.getRect(page(box)).left, area.left);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 170));
      expect(tester.getRect(page(box)), area);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);

      // The page below has not moved, and is there again
      await begin(tester, () => runtime.shell.run('nav.close'));
      expect(tester.getRect(page('/beds/area/overview')), area);
      await tester.pump(const Duration(milliseconds: 170));
      expect(page(box), findsOneWidget);
      await tester.pumpAndSettle();
      expect(page(box), findsNothing);
      expect(uri(), '/beds?plants=rose&area=overview');
    });

    testShell('shows a flow without a move, and takes it away', (tester) async {
      runtime = await showGreenhouse(tester, at: '/plan');
      const flow = '/plan/tidy';
      final plan = tester.getRect(page('/plan'));

      await begin(tester, () => runtime.shell.navigate(flow));
      expect(tester.getRect(page(flow)), plan);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(page(flow)), plan);
      await tester.pumpAndSettle();

      await begin(tester, () => runtime.shell.run('flow.cancel'));
      await tester.pump(const Duration(milliseconds: 16));
      expect(page(flow), findsNothing);
      expect(page('/plan').hitTestable(), findsOneWidget);
      await tester.pumpAndSettle();
      expect(page(flow, skipOffstage: false), findsNothing);
    });

    testShell('takes only what the sheet covers out of use', (tester) async {
      final semantics = tester.ensureSemantics();
      runtime = await showGreenhouse(tester, at: '/beds');
      runtime.shell.navigate(box);
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel(RegExp('Pour')), findsNothing);
      expect(find.semantics.byLabel(RegExp('Spray')), findsOne);
      expect(find.text('Pour: 0').hitTestable(), findsNothing);
      await tester.tap(find.text('Spray: 0'));
      await tester.pumpAndSettle();
      expect(water(), 1);

      // Beside it everything goes on, and the sheet stays
      runtime.shell.navigate('/beds/plants/tulip');
      await tester.pumpAndSettle();
      expect(page('/beds/plants/tulip').hitTestable(), findsOneWidget);
      expect(page(box), findsOneWidget);
      semantics.dispose();
    });

    testShell('leaves what shows through in use', (tester) async {
      runtime = await showGreenhouse(
        tester,
        module: const Greenhouse(showsBehind: true),
        at: '/beds/area/tools',
      );
      final semantics = tester.ensureSemantics();
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel(RegExp('Pour')), findsOne);
      semantics.dispose();
    });

    testShell('moves the other pages of a sheet to the side', (tester) async {
      runtime = await showGreenhouse(tester, at: box);
      const rake = '/beds/area/tools/rake';
      await begin(tester, () => runtime.shell.navigate(rake));
      expect(tester.getTopLeft(page(rake)).dy, tester.getTopLeft(page(box)).dy);
      expect(tester.getTopLeft(page(rake)).dx, greaterThan(400));
      await tester.pumpAndSettle();
      runtime.shell.run('nav.up');
      await tester.pumpAndSettle();
      expect(page(box), findsOneWidget);
    });

    testShell('lets a sheet come from below also with its place', (
      tester,
    ) async {
      runtime = await showGreenhouse(tester);
      const notes = '/plan/notes/all';
      await begin(tester, () => runtime.shell.navigate(notes));
      final bottom = tester.getRect(page('/')).bottom;
      expect(tester.getRect(page(notes)).top, bottom);
      await tester.pumpAndSettle();
      expect(tester.getRect(page(notes)), tester.getRect(page('/plan')));

      // Its place is left, and it moves out
      await begin(tester, () => runtime.shell.navigate('/beds'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(page(notes), findsOneWidget);
      await tester.pumpAndSettle();
      expect(page(notes), findsNothing);

      // Closed on its own it comes on its own
      runtime.shell.navigate('/plan');
      await tester.pumpAndSettle();
      expect(page(notes), findsNothing);
      runtime.shell.navigate(notes);
      await tester.pumpAndSettle();
      expect(page(notes).hitTestable(), findsOneWidget);
    });

    testShell('shows a flow over a workflow, which stays below', (
      tester,
    ) async {
      runtime = await showGreenhouse(tester, at: '/plan/setup/hose');
      const hose = '/hoses/list/hose';
      final below = tester.element(page('/plan/setup/hose'));
      runtime.shell.openFlow(runtime.tree.childByPath(hose));
      await tester.pumpAndSettle();
      expect(page(hose).hitTestable(), findsOneWidget);
      runtime.shell.run('flow.confirm');
      await tester.pumpAndSettle();
      expect(page(hose), findsNothing);
      expect(tester.element(page('/plan/setup/hose')), same(below));
      expect(uri(), '/plan/setup/hose');
    });

    testShell('tells when everything has come to rest', (tester) async {
      runtime = await showGreenhouse(tester);
      final settled = runtime.supply.settled;
      runtime.shell.navigate('/plan/notes');
      await tester.pump();
      expect(settled.product, isFalse);
      await tester.pumpAndSettle();
      expect(settled.product, isTrue);
    });
  });

  testShell('RegionOutlet shows the pages of a region', (tester) async {
    runtime = await show(tester, at: '/editor');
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

  testShell('ShellSheets follows another region', (tester) async {
    runtime = await showGreenhouse(tester, at: '/beds/area/tools');
    final area = runtime.route.activeRegions.firstWhere(
      (e) => e.tree.key == 'area',
    );
    Future<void> pumpAt(GgRouteTreeNode node) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ShellBody(runtime: runtime, look: _SheetsLook(node)),
      ),
    );
    await pumpAt(runtime.route);
    expect(page(box), findsNothing);
    await pumpAt(area);
    await tester.pumpAndSettle();
    expect(page(box), findsOneWidget);
  });
}

/// Shows the sheets of one region, and nothing else
class _SheetsLook extends PlainLook {
  const _SheetsLook(this.node);

  final GgRouteTreeNode node;

  @override
  Widget buildFrame(BuildContext context, Widget pages) =>
      ShellSheets(node: node, child: const Text('Below'));
}
