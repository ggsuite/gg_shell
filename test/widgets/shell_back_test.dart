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
import '../greenhouse.dart';

/// A look whose router knows no back button
class _BareLook extends PlainLook {
  const _BareLook();

  @override
  Widget buildApp(BuildContext context, ShellRouting routing) => Directionality(
    textDirection: TextDirection.ltr,
    child: Router<Object>(routerDelegate: routing.delegate),
  );
}

void main() {
  // What the system was told last
  bool? canGoBack;

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  // Only an app that is in use tells the system
  void listen(WidgetTester tester, List<String> calls) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          canGoBack = call.arguments as bool;
        }
        calls.add(call.method);
        return null;
      },
    );
  }

  group('ShellBack', () {
    testShell('goes back in the shell, and leaves the app at the start', (
      tester,
    ) async {
      final calls = <String>[];
      listen(tester, calls);
      final runtime = await showGreenhouse(tester);
      String uri() => '${runtime.shell.navigation.uri}';
      expect(canGoBack, isFalse);

      runtime.shell
        ..navigate('/plan/setup/hose')
        ..run('workflow.steps');
      await tester.pumpAndSettle();
      expect(uri(), '/plan/setup/hose?setup-steps=all');
      expect(canGoBack, isTrue);

      final seen = <String>[];
      while (canGoBack!) {
        await pressBack(tester);
        seen.add(uri());
      }
      expect(seen, ['/plan/setup/hose', '/plan/setup/source', '/plan', '/']);

      calls.clear();
      await pressBack(tester);
      expect(calls, contains('SystemNavigator.pop'));
    });

    testShell('asks what is within the screen as well', (tester) async {
      listen(tester, []);
      final navigator = GlobalKey<NavigatorState>();
      final runtime = ShellRuntime(const Greenhouse());
      await tester.pumpWidget(
        ShellApp(
          runtime: runtime,
          look: const PlainLook(),
          wrap: (_, screen) => Navigator(
            key: navigator,
            onGenerateRoute: (_) =>
                PageRouteBuilder<void>(pageBuilder: (_, _, _) => screen),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(canGoBack, isFalse);
      navigator.currentState!
          .push(
            PageRouteBuilder<void>(
              pageBuilder: (_, _, _) => const Text('Dialog'),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      expect(canGoBack, isTrue);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(canGoBack, isFalse);
    });

    testShell('stays out of the way without a back button', (tester) async {
      await tester.pumpWidget(
        ShellApp(
          runtime: ShellRuntime(const Greenhouse()),
          look: const _BareLook(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Welcome'), findsOneWidget);
      expect(find.byType(BackButtonListener), findsNothing);
    });
  });
}
