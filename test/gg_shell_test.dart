// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell/gg_shell.dart';
import 'package:flutter_test/flutter_test.dart' show expect, group, test;

void main() {
  group('GgShell', () {
    test('greets with the greeting', () {
      expect(const GgShell(greeting: 'Hi').greet('Ada'), 'Hi, Ada!');
    });

    test('example() greets with Hello', () {
      expect(GgShell.example().greet('Ada'), 'Hello, Ada!');
      expect(GgShell.example(greeting: 'Hey').greeting, 'Hey');
    });
  });
}
