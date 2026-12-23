// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../garden.dart';

void main() {
  testWidgets('ShellLook adds nothing around a shell by default', (
    tester,
  ) async {
    const child = Text('x', textDirection: TextDirection.ltr);
    await tester.pumpWidget(
      Builder(
        builder: (context) => const PlainLook().buildTheme(context, child),
      ),
    );
    expect(find.text('x'), findsOneWidget);
  });
}
