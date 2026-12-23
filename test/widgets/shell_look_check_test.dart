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

  test('missingInLook(runtime, look) finds what nobody can draw', () {
    final runtime = ShellRuntime(const TestGarden());
    expect(missingInLook(runtime, const PlainLook()), isEmpty);

    runtime.tree.childByPath('/beds').addChildren([
      Ui.textField('t', label: 'T', value: '#t'),
      Ui.page(
        'p',
        label: 'P',
        tile: tile(icon: 'rose'),
        rents: rent(icon: 'tulip', navLeft: {'action': 'undo', 'icon': 'lily'}),
      ),
    ]);
    runtime.shell.actions['fly'] = ShellAction(
      icon: 'bird',
      label: 'Fly',
      run: (_) {},
    );
    expect(missingInLook(runtime, const PlainLook()), [
      'action fly: there is no icon "bird"',
      '/beds/t: nothing draws a "text"',
      '/beds/p: there is no icon "tulip"',
      '/beds/p: there is no icon "rose"',
      '/beds/p: there is no icon "lily"',
    ]);
    runtime.dispose();
  });
}
