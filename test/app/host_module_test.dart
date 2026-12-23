// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_shell_core/gg_shell_core.dart';

import '../garden.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('HostModule runs an app alone, with what it needs', () {
    final runtime = ShellRuntime(const HostModule(TapsModule()));
    final taps = runtime.tree.childByPath('/taps');
    expect(elementsOf(taps).map((e) => e.key), ['well']);
    expect(ShellReader(runtime.shell).slots['icon'], 'sparkles');
    runtime.dispose();
  });
}
