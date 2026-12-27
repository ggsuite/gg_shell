// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_shell_core/gg_shell_core.dart';

import '../garden.dart';
import '../greenhouse.dart';

void main() {
  group('the page with all steps', () {
    testShell('shows how far the user is, and leads anywhere', (tester) async {
      final semantics = tester.ensureSemantics();
      final runtime = await showGreenhouse(tester, at: '/plan/setup');
      final shell = runtime.shell..run(StepsPage.action);
      await tester.pumpAndSettle();
      for (final text in ['› source', '· hose', '– days']) {
        expect(find.text(text).hitTestable(), findsOneWidget);
      }
      expect(
        tester.getSemantics(find.text('› source')),
        isSemantics(
          label: 'source',
          value: 'current step',
          isButton: true,
          isSelected: true,
          isEnabled: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('– days')),
        isSemantics(label: 'days', value: 'locked', isEnabled: false),
      );

      // A locked one says what is missing, and nothing else happens
      await tester.tap(find.text('– days'));
      await tester.pumpAndSettle();
      final hints = tester.element(find.text('– days')).hints;
      expect(hints.hint?.text, 'Choose a hose');
      expect(shell.navigation.uri.query, 'setup-steps=all');

      await tester.tap(find.text('· hose'));
      await tester.pumpAndSettle();
      expect('${shell.navigation.uri}', '/plan/setup/hose');
      expect(find.text('✓ source'), findsNothing);
      shell.run(StepsPage.action);
      await tester.pumpAndSettle();
      expect(find.text('✓ source'), findsOneWidget);
      semantics.dispose();
    });

    testShell('stays as it is while it moves out', (tester) async {
      final runtime = await showGreenhouse(
        tester,
        at: '/plan/setup?setup-steps=all',
      );
      expect(find.text('› source'), findsOneWidget);
      runtime.shell.navigate('/beds');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('› source'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('› source'), findsNothing);
    });
  });

  group('ShellStep', () {
    ShellStep step(StepStatus status, {String? lockedBy}) => ShellStep(
      label: 'File',
      summary: '3 s',
      status: status,
      lockedBy: lockedBy,
      onOpen: () {},
    );

    test('says how it stands', () {
      expect(step(StepStatus.done).spoken, ShellText.stepDone);
      expect(step(StepStatus.problem).spoken, ShellText.stepProblem);
      expect(step(StepStatus.pending).spoken, ShellText.stepPending);
      expect(step(StepStatus.current).spoken, ShellText.stepCurrent);
      final locked = step(StepStatus.pending, lockedBy: 'Not yet');
      expect(locked.isLocked, isTrue);
      expect(locked.spoken, ShellText.stepLocked);
    });

    testShell('can stand for anything an app goes through', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        ShellApp(
          runtime: ShellRuntime(const Greenhouse()),
          look: const PlainLook(),
          wrap: (context, _) =>
              context.look.buildSteps(context, [step(StepStatus.problem)]),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('! File')),
        isSemantics(label: 'File', value: '3 s, incomplete'),
      );
      semantics.dispose();
    });
  });
}
