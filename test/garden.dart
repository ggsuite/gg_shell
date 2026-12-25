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
import 'package:gg_tree_supply_chain/gg_tree_supply_chain.dart';
import 'package:supply_chain/supply_chain.dart';

import '../example/gg_shell_example.dart';

export '../example/gg_shell_example.dart' show PlainLook;

/// Water taps: an app that is put into others, and needs a list from outside
class TapsModule extends AppModule {
  const TapsModule();

  @override
  String get key => 'taps';

  @override
  Tree<Json> buildUiTree() => Ui.app(
    key,
    label: 'Taps',
    view: 'list',
    rents: rent(search: 'filter', toolbar: ['open', 'undo'], navRight: 'open'),
  )..data['elementsFrom'] = ['>list'];

  @override
  Map<String, PlaceBuilder> get views => {'list': (_, _) => const Text('List')};

  @override
  Map<String, ShellAction> get actions => {
    'open': ShellAction(icon: 'taps.tap', label: 'Open', run: (_) {}),
  };

  @override
  Map<String, SearchTenant> get searches => const {'filter': SearchTenant()};

  @override
  Map<String, ShellIconBuilder> get icons => {
    'taps.tap': (_, _, _) => const Text('tap icon'),
  };

  @override
  Map<String, Tree<Json>> createInputs() => {
    'list': Ui.data(
      'tapList',
      values: {'well': false},
      children: [Ui.toggle('well', label: 'Well', value: '#well')],
    ),
  };
}

/// A garden with everything a shell can show
/// - [showsBehind] Does the dialog show what is behind it?
class TestGarden extends AppModule {
  const TestGarden({this.showsBehind = false, this.overlayShows = false});

  final bool showsBehind;
  final bool overlayShows;

  @override
  String get key => 'garden';

  @override
  Tree<Json> buildUiTree() => Ui.app(
    key,
    label: text('Garden', de: 'Garten'),
    view: 'start',
    rents: rent(search: 'all', toolbarGlobal: ['search']),
    children: [
      Ui.page(
        'beds',
        label: 'Beds',
        help: 'All beds',
        undo: true,
        values: {'water': 30},
        rents: rent(toolbar: ['undo', 'redo']),
        children: [
          Ui.number(
            'water',
            label: 'Water',
            help: 'How much water',
            value: '#water',
            min: 0,
            max: 100,
            step: 10,
          ),
          Ui.control('color', kind: 'color', label: 'Color', value: '#color'),
          Ui.trigger('dry', label: 'Dry out', action: 'dry'),
          Ui.element('note', label: 'A note'),
          Ui.dialog(
            'info',
            label: 'Info',
            showsBehind: showsBehind,
            children: [Ui.element('text', label: 'Info text')],
          ),
        ],
      ),
      Ui.page(
        'editor',
        label: 'Editor',
        view: 'editor',
        children: [
          Ui.region(
            'bed',
            label: 'Bed',
            children: [
              Ui.item('herbs', label: 'Herbs', values: {'soil': 'sand'}),
              Ui.item('roses', label: 'Roses'),
            ],
          ),
        ],
      ),
      Ui.page(
        'plan',
        label: 'Plan',
        values: {'name': '', 'source': 'tap'},
        children: [
          Ui.workflow(
            'setup',
            label: 'Setup',
            steps: [
              Ui.step('name', label: 'Name', help: 'N', status: 'stepStatus'),
              Ui.step(
                'taps',
                label: 'Which taps',
                help: 'T',
                onlyIf: ('source', 'tap'),
              ),
              Ui.step('days', label: 'Days', help: 'D'),
            ],
          ),
        ],
      ),
      Ui.data(
        'tapList',
        values: {'well': true},
        children: [Ui.toggle('well', label: 'Well', value: '#well')],
      ),
      Ui.region(
        'settings',
        label: 'Settings',
        isOverlay: true,
        children: [
          Ui.page(
            'menu',
            label: 'Menu',
            showsBehind: overlayShows,
            children: [Ui.element('hello', label: 'Settings text')],
          ),
          Ui.page('about', label: 'About'),
        ],
      ),
    ],
  );

  @override
  Map<String, PlaceBuilder> get views => {
    'start': (_, _) => const Text('Welcome'),
    'editor': (_, _) => const RegionOutlet('bed'),
  };

  @override
  Map<String, ShellAction> get actions => {
    'dry': ShellAction(
      icon: 'check',
      label: 'Dry',
      blockedBy: (c) =>
          c.place.get<int>('#values/water') == 0 ? 'It is dry already' : null,
      run: (c) => c.shell.edit(() => c.place.set('./#values/water', 0)),
    ),
  };

  @override
  Map<String, SearchTenant> get searches => {
    'all': SearchTenant(results: (_, _, query) => Text('Found $query')),
  };

  @override
  Map<String, ControlKind> get controls => {
    'color': ControlKind(
      check: (_, value) => value == 'red' || value == 'blue',
      builder: (_, control) => GestureDetector(
        onTap: () => control.set('blue'),
        child: Text('Color is ${control.value}'),
      ),
    ),
  };

  @override
  List<Mount> get mounts => const [
    Mount(TapsModule(), inputs: {'list': 'tapList'}),
    Mount(
      TapsModule(),
      at: 'plan/setup/taps',
      inputs: {'list': 'tapList'},
      asDialog: true,
    ),
  ];

  @override
  void onMount(MountedApp app) {
    UiSupplyChain.addValue<String>(
      scope: app.scope,
      key: 'name',
      node: app.node.childByPath('/plan'),
      path: 'name',
      initial: '',
    );
    NodeBluePrint<Map<String, StepReport>>(
      key: 'stepStatus',
      initialProduct: const {},
      suppliers: const ['name'],
      produce: (components, _, _) => {
        '/plan/setup/name': components.first == ''
            ? const StepReport(status: 'problem', blockedBy: 'Enter a name')
            : const StepReport(status: 'done'),
      },
    ).addTo(app.scope);
  }
}

/// Shows [module] in the plain look, opens a place and waits
Future<ShellRuntime> show(
  WidgetTester tester, {
  AppModule module = const TestGarden(),
  String at = '/',
}) async {
  final runtime = ShellRuntime(module);
  await tester.pumpWidget(ShellApp(runtime: runtime, look: const PlainLook()));
  runtime.shell.navigate(at);
  await tester.pumpAndSettle();
  return runtime;
}

/// The supply chain checks for a few milliseconds whether nodes take too
/// long. No timer must be left at the end of a test.
void testShell(String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    });
