// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter_test/flutter_test.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

import '../garden.dart';

class _Empty extends AppModule {
  const _Empty();

  @override
  String get key => 'empty';

  @override
  Tree<Json> buildUiTree() => Ui.app(key, label: 'Empty');
}

void main() {
  test('AppModule needs nothing but a key and a tree', () {
    const module = _Empty();
    expect(module.views, isEmpty);
    expect(module.actions, isEmpty);
    expect(module.searches, isEmpty);
    expect(module.icons, isEmpty);
    expect(module.controls, isEmpty);
    expect(module.mounts, isEmpty);
    expect(module.createInputs(), isEmpty);
  });

  group('MountedApp.adopt(nodes)', () {
    test('makes the ids of the app unique, and leaves the others', () {
      const module = TapsModule();
      final node = module.buildUiTree();
      final app = MountedApp(module: module, node: node, prefix: 'garden/taps')
        ..adopt(node);
      expect(app.id('open'), 'garden/taps:open');
      expect(node.data['view'], 'garden/taps:list');
      expect(node.data['toolbar'], ['garden/taps:open', 'undo']);
      expect(node.data['navRight'], {'action': 'garden/taps:open'});
      expect(node.data['search'], {'tenant': 'garden/taps:filter'});

      // The dots of a subtitle run an action, too
      final page = Ui.page(
        'files',
        label: 'Files',
        rents: rent(subtitle: {'progress': true, 'action': 'open'}),
      );
      app.adopt(page);
      expect(page.data['subtitle'], {
        'progress': true,
        'action': 'garden/taps:open',
      });

      // So do the entries of a menu
      final list = Ui.page(
        'list',
        label: 'List',
        rents: rent(
          menu: [
            ['open', 'undo'],
          ],
          menuGlobal: [
            ['open'],
          ],
        ),
      );
      app.adopt(list);
      expect(list.data['menu'], [
        ['garden/taps:open', 'undo'],
      ]);
      expect(list.data['menuGlobal'], [
        ['garden/taps:open'],
      ]);
    });

    test('makes the ids of a second menu unique as well', () {
      const module = TapsModule();
      final app = MountedApp(
        module: module,
        node: module.buildUiTree(),
        prefix: 'taps',
      );
      const more = ShellAction(
        icon: 'more',
        label: 'More',
        children: ['open', 'undo'],
      );
      expect(app.adoptAction(more).children, ['taps:open', 'undo']);
      const plain = ShellAction(icon: 'x', label: 'X');
      expect(app.adoptAction(plain), same(plain));
    });

    test('changes nothing in the outermost app', () {
      const module = TapsModule();
      final app = MountedApp(
        module: module,
        node: module.buildUiTree(),
        prefix: '',
      );
      expect(app.id('open'), 'open');
    });
  });
}
