// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_shell_core/gg_shell_core.dart';

void main() {
  final tree = Ui.page(
    'root',
    label: 'Root',
    undo: true,
    values: {'n': 1, 's': 'sand'},
    children: [
      Ui.page(
        'page',
        label: 'Page',
        values: {},
        children: [
          Ui.number(
            'n',
            label: text('Number', de: 'Zahl'),
            value: '#n',
            min: 0,
            max: 9,
            unit: 'l',
          ),
          Ui.choice(
            's',
            label: 'Soil',
            value: '#s',
            options: const [
              UiOption('sand', label: 'Sand'),
              UiOption('clay'),
            ],
          ),
          Ui.textField('t', label: 'Text', value: '#t', maxLength: 5),
          Ui.trigger('go', label: 'Go now', action: 'undo'),
          Ui.element('plain', label: 'Plain'),
        ],
      ),
    ],
  );
  final shell = Shell(
    tree: tree,
    navigation: TreeNavigation(tree),
    actions: coreActionsOf(const ShellTexts()),
    languages: ['de'],
  )..navigate('/page');

  ShellControl control(String key) =>
      ShellControl(shell: shell, element: tree.childByPath('/page/$key'));

  group('ShellControl', () {
    test('gives name, limits and value of a number', () {
      final number = control('n');
      expect(number.kind, UiControl.number);
      expect(number.label, 'Zahl');
      expect((number.min, number.max, number.step), (0, 9, 1));
      expect(number.unit, 'l');
      expect(number.value, 1);
      expect(number.inheritedFrom, 'Root');
      expect(number.overrides, isFalse);
      expect(control('t').maxLength, 5);
      expect(control('plain').kind, UiControl.label);
    });

    test('sets its own value and brings the inherited one back', () {
      final number = control('n')..set(5);
      expect(number.value, 5);
      expect(number.inheritedFrom, isNull);
      expect(number.overrides, isTrue);
      number.reset();
      expect(number.value, 1);
      expect(number.set(10).isOk, isFalse);
    });

    test('gives the options of a choice', () {
      expect(control('s').style, 'segments');
      expect(
        [for (final e in control('s').options) (e.value, e.label, e.isChosen)],
        [('sand', 'Sand', true), ('clay', 'clay', false)],
      );
    });

    test('action has the name of the element', () {
      expect(control('go').action['label'], 'Go now');
      expect(control('go').action['action'], 'undo');
    });
  });

  test('ShellGesture joins changes of one owner until the next start', () {
    final gesture = ShellGesture();
    final first = gesture.of(control('n'));
    expect(gesture.of(control('n')), same(first));
    gesture.start();
    expect(gesture.of(control('n')), isNot(same(first)));
  });
}
