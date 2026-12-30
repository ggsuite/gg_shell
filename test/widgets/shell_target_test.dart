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
  group('ShellTarget', () {
    var taps = 0;
    setUp(() => taps = 0);

    // Shows one target in a shell, and returns the hints of the shell
    Future<ShellHints> pump(
      WidgetTester tester,
      ShellRuntime runtime, {
      String? reason,
      bool hasTarget = true,
    }) async {
      await tester.pumpWidget(
        ShellApp(
          runtime: runtime,
          look: const PlainLook(),
          wrap: (_, screen) => Column(
            children: [
              if (hasTarget)
                ShellTarget(
                  label: 'Bell',
                  value: 'at the door',
                  isEnabled: reason == null,
                  isSelected: true,
                  reason: reason,
                  onTap: () => taps++,
                  child: const SizedBox.square(dimension: 40),
                ),
              Expanded(child: screen),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester.element(find.byType(ShellPages)).hints;
    }

    testShell('does what it stands for', (tester) async {
      final semantics = tester.ensureSemantics();
      final hints = await pump(tester, ShellRuntime(const TestGarden()));
      await tester.tap(find.byType(ShellTarget));
      expect(taps, 1);
      expect(hints.hint, isNull);
      expect(
        tester.getSemantics(find.byType(ShellTarget)),
        isSemantics(
          label: 'Bell',
          value: 'at the door',
          isButton: true,
          isEnabled: true,
          isSelected: true,
        ),
      );
      semantics.dispose();
    });

    testShell('says why it cannot, as long as that holds', (tester) async {
      final semantics = tester.ensureSemantics();
      final runtime = ShellRuntime(const TestGarden());
      final hints = await pump(tester, runtime, reason: 'No power');
      expect(
        tester.getSemantics(find.byType(ShellTarget)),
        isSemantics(label: 'Bell', hint: 'No power', isEnabled: false),
      );
      semantics.dispose();
      await tester.tap(find.byType(ShellTarget));
      expect(hints.hint?.text, 'No power');
      expect(taps, 0);

      await pump(tester, runtime);
      expect(hints.hint, isNull);

      await pump(tester, runtime, reason: 'No power');
      await tester.tap(find.byType(ShellTarget));
      expect(hints.hint, isNotNull);
      await pump(tester, runtime, hasTarget: false);
      expect(hints.hint, isNull);
    });
  });
}
