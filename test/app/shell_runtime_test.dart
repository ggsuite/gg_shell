// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:supply_chain/supply_chain.dart';

import '../garden.dart';

/// Brings an icon or a kind of control under an id somebody else has
class _Clash extends AppModule {
  const _Clash({this.icon, this.control, this.mounts = const []});

  final String? icon;
  final String? control;

  @override
  final List<Mount> mounts;

  @override
  String get key => 'clash';

  @override
  Tree<Json> buildUiTree() => Ui.app(key, label: 'Clash');

  @override
  Map<String, ShellIconBuilder> get icons => {
    ?icon: (_, _, _) => const Text('other'),
  };

  @override
  Map<String, ControlKind> get controls => {
    ?control: ControlKind(
      check: (_, _) => true,
      builder: (_, _) => const Text('other'),
    ),
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ShellRuntime runtime;
  setUp(() => runtime = ShellRuntime(const TestGarden()));
  tearDown(() => runtime.dispose());

  Tree<Json> at(String path) => runtime.tree.childByPath(path);
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 5));

  group('ShellRuntime', () {
    test('mounts the same app twice, both with the same input', () {
      for (final path in ['/taps', '/plan/setup/taps/taps']) {
        expect(elementsOf(at(path)).single, same(at('/tapList/well')));
      }
      expect(UiNode(at('/plan/setup/taps/taps')).isModal, isTrue);
      expect(runtime.icons.keys, ['taps.tap']);
      expect(runtime.appOf(at('/tapList')).prefix, '');
      expect(runtime.appOf(at('/taps')).prefix, 'taps');
      expect(runtime.views.keys, contains('taps:list'));

      // What is not in the tree anymore counts to the outermost app
      final removed = Ui.page('removed', label: 'Removed');
      expect(runtime.appOf(removed), runtime.apps.first);
    });

    test('puts an app into a place while it runs', () async {
      final host = runtime.apps.first;
      host.runtimeMount(
        at('/beds'),
        const Mount(TapsModule(), inputs: {'list': 'tapList'}),
      );
      runtime.shell.navigate('/beds/taps');
      expect('${runtime.shell.navigation.uri}', '/beds/taps');
      expect(runtime.appOf(at('/beds/taps')).prefix, 'beds/taps');
    });

    test('takes values for the controls of an app put in while it runs', () {
      runtime.apps.first.runtimeMount(at('/beds'), const Mount(_Dial()));
      final dial = at('/beds/dial/angle');
      expect(runtime.shell.setValue(dial, 400).isOk, isFalse);
      expect(runtime.shell.setValue(dial, 90).isOk, isTrue);
      expect(UiValue(dial).value, 90);
    });

    test('an app inside another one uses the inputs of its host', () {
      const inner = Mount(TapsModule(), inputs: {'list': '>all'});
      final host = runtime.appOf(at('/taps'));
      host.runtimeMount(at('/taps'), inner);
      expect(at('/taps/taps').data['inputs'], {'list': '>all'});
      host.runtimeMount(
        at('/editor'),
        const Mount(TapsModule(), inputs: {'list': 'x'}),
      );
      expect(at('/editor/taps').data['inputs'], {'list': 'taps/x'});
    });

    test('refuses two apps with the same id for an icon or control', () {
      expect(
        () => ShellRuntime(
          const _Clash(icon: 'taps.tap', mounts: [Mount(TapsModule())]),
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'The icon "taps.tap" of TapsModule is there already, _Clash '
                'brings it.',
          ),
        ),
      );
      expect(
        () => ShellRuntime(const _Clash(control: UiControl.toggle)),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'The control "toggle" of _Clash is there already.',
          ),
        ),
      );
    });

    test('checks the values of the controls an app brings', () {
      final color = at('/beds/color');
      expect(runtime.shell.setValue(color, 'green').isOk, isFalse);
      expect(runtime.shell.setValue(color, 'red').isOk, isTrue);
    });

    test('asks the apps for the status of the steps', () async {
      runtime.shell.navigate('/plan/setup/name');
      await settle();
      expect(runtime.shell.run('workflow.next').reason, 'Enter a name');
      at('/plan').set('./#values/name', 'South');
      await settle();
      expect(runtime.shell.run('workflow.next').isOk, isTrue);
    });

    test('gives every workflow the page with all its steps', () async {
      final page = StepsPage.of(at('/plan/setup'))!;
      expect(
        page.data[UiKey.label],
        isA<Json>().having((e) => e['de'], 'de', 'Alle Schritte'),
      );

      // Also one that comes later
      runtime.apps.first.runtimeMount(at('/editor'), const Mount(_Tour()));
      final tour = at('/editor/tour/walk');
      expect(StepsPage.of(tour), isNotNull);
      runtime.shell.navigate(tour.path);
      await settle();
      expect(runtime.shell.run(StepsPage.action).isOk, isTrue);
      expect(
        runtime.shell.navigation.uri.queryParameters,
        containsPair('walk-steps', 'all'),
      );
    });

    test('leads on when the step the user is at is skipped', () {
      runtime.shell
        ..navigate('/plan/setup/taps')
        ..edit(() => at('/plan').set('./#values/source', 'can'));
      expect('${runtime.shell.navigation.uri}', isNot(endsWith('/taps')));
    });

    test('opens the search for a deep link, and ends it', () async {
      runtime.shell.navigate('/?q=rose');
      await settle();
      expect(runtime.query.value, 'rose');
      expect(runtime.shell.isSearching, isTrue);

      runtime.shell.isSearching = false;
      expect(runtime.query.value, '');
      runtime.shell.languages = ['de'];
      expect(runtime.supply.languages.product, ['de']);
    });

    test('ends the search where no place rents it anymore', () async {
      runtime.shell.run('search');
      runtime.tree.remove('./#search');
      runtime.query.value = 'rose';
      await settle();
      expect(runtime.shell.isSearching, isFalse);
    });

    test('says its own words in the languages of the host', () {
      final spanish = ShellRuntime(
        const TestGarden(),
        languages: const ['es'],
        texts: const ShellTexts({
          'es': {ShellText.noSuchPlace: 'No existe'},
        }),
      );
      final shell = spanish.shell;
      expect(shell.textOf(shell.navigate('/nope').reason), 'No existe');
      spanish.dispose();
    });

    test('several can share one supply chain', () async {
      final parent = Scope.root(key: 'parent', scm: Scm());
      ShellRuntime create(String key) =>
          ShellRuntime(const TestGarden(), parentScope: parent, scopeKey: key);
      final a = create('a');
      final b = create('b');

      a.shell.navigate('/beds');
      expect('${a.shell.navigation.uri}', '/beds');
      expect('${b.shell.navigation.uri}', '/');
      a.dispose();
      expect(parent.isDisposed, isFalse);
      expect(parent.child('a'), isNull);
      b.shell.navigate('/editor');
      await settle();
      expect(b.supply.scope.isDisposed, isFalse);
      b.dispose();
    });

    test('does nothing anymore after dispose()', () async {
      final runtime = ShellRuntime(const TestGarden());
      final shell = runtime.shell..navigate('/beds');
      runtime.dispose();
      shell
        ..languages = ['de']
        ..isSearching = false
        ..edit(() {});
      await settle();
      expect(runtime.supply.scope.isDisposed, isTrue);
    });
  });
}

/// An app with a kind of control nobody else has
class _Dial extends AppModule {
  const _Dial();

  @override
  String get key => 'dial';

  @override
  Tree<Json> buildUiTree() => Ui.app(
    key,
    label: 'Dial',
    children: [
      Ui.control('angle', kind: 'dial', label: 'Angle', value: '#angle'),
    ],
  );

  @override
  Map<String, ControlKind> get controls => {
    'dial': ControlKind(
      check: (_, value) => value is int && value < 360,
      builder: (_, control) => Text(control.label),
    ),
  };
}

/// An app that is a workflow
class _Tour extends AppModule {
  const _Tour();

  @override
  String get key => 'tour';

  @override
  Tree<Json> buildUiTree() => Ui.app(
    key,
    label: 'Tour',
    children: [
      Ui.workflow(
        'walk',
        label: 'Walk',
        steps: [
          for (final key in ['start', 'end'])
            Ui.step(key, label: key, help: key),
        ],
      ),
    ],
  );
}
