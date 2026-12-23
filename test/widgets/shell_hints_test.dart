// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';

void main() {
  testWidgets('ShellHints shows one hint at a time', (tester) async {
    await tester.pumpWidget(
      const Column(children: [SizedBox(height: 1), SizedBox(height: 2)]),
    );
    final [a, b] = tester.elementList(find.byType(SizedBox)).toList();
    final hints = ShellHints();
    var changes = 0;
    hints
      ..addListener(() => changes++)
      ..toggle(ShellHint(text: 'A', target: a))
      ..toggle(ShellHint(text: 'B', target: b));
    expect(hints.hint?.text, 'B');

    hints.close(of: a);
    expect(hints.hint?.text, 'B');
    hints.toggle(ShellHint(text: 'B again', target: b));
    expect(hints.hint, isNull);
    expect(hints.closeTopmost(), isFalse);

    hints.toggle(ShellHint(text: 'A', target: a));
    expect(hints.closeTopmost(), isTrue);
    expect(changes, 5);

    // A widget may close its hint after the screen is gone
    hints
      ..dispose()
      ..close();
  });
}
