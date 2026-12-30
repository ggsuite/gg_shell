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

import 'garden.dart';

/// A greenhouse with all that comes from below:
///
/// - `tools`: a sheet over the right half of the beds
/// - `hoses`: a sheet over everything, with a dialog opened from several places
/// - `setup`: a workflow with a page of all its steps
class Greenhouse extends AppModule {
  const Greenhouse({this.showsBehind = false});

  /// Do the tools show what is behind them?
  final bool showsBehind;

  @override
  String get key => 'greenhouse';

  @override
  Tree<Json> buildUiTree() => Ui.app(
    key,
    label: 'Greenhouse',
    view: 'start',
    children: [
      Ui.page(
        'beds',
        label: 'Beds',
        view: 'beds',
        undo: true,
        values: {'water': 0, 'hose': 'none'},
        children: [
          Ui.region(
            'plants',
            label: 'Plants',
            children: [
              Ui.item('rose', label: 'Rose'),
              Ui.item('tulip', label: 'Tulip'),
            ],
          ),
          Ui.region(
            'area',
            label: 'Area',
            children: [
              Ui.page(
                'overview',
                label: 'Overview',
                children: [_water('Pour')],
              ),
              Ui.page('soil', label: 'Soil'),
              Ui.sheet(
                'tools',
                label: 'Tools',
                children: [
                  Ui.page(
                    'box',
                    label: 'Box',
                    showsBehind: showsBehind,
                    children: [_water('Spray')],
                  ),
                  Ui.page('rake', label: 'Rake'),
                ],
              ),
            ],
          ),
        ],
      ),
      Ui.page(
        'plan',
        label: 'Plan',
        undo: true,
        values: {'hose': 'none'},
        children: [
          Ui.workflow(
            'setup',
            label: 'Setup',
            steps: [
              for (final key in ['source', 'hose', 'days'])
                Ui.step(key, label: key, help: key, status: 'reports'),
            ],
          ),
          Ui.sheet(
            'notes',
            label: 'Notes',
            children: [Ui.page('all', label: 'All notes')],
          ),
          Ui.dialog('tidy', label: 'Tidy up', inPlace: true),
        ],
      ),
      Ui.sheet(
        'hoses',
        label: 'Hoses',
        children: [
          Ui.page(
            'list',
            label: 'List',
            children: [Ui.dialog('hose', label: 'New hose')],
          ),
        ],
      ),
    ],
  );

  // ...........................................................................
  static Tree<Json> _water(String label) => Ui.number(
    label.toLowerCase(),
    label: label,
    value: '#water',
    min: 0,
    max: 9,
  );

  // ...........................................................................
  @override
  Map<String, PlaceBuilder> get views => {
    'start': (_, _) => const Text('Welcome'),
    'beds': (_, _) => const Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: RegionOutlet('plants')),
        Expanded(child: RegionOutlet('area')),
      ],
    ),
  };

  // ...........................................................................
  @override
  void onMount(MountedApp app) {
    const NodeBluePrint<Map<String, StepReport>>(
      key: 'reports',
      initialProduct: {
        '/plan/setup/hose': StepReport(
          status: 'problem',
          blockedBy: 'Choose a hose',
        ),
      },
    ).addTo(app.scope);
  }
}

/// Shows the greenhouse
Future<ShellRuntime> showGreenhouse(
  WidgetTester tester, {
  Greenhouse module = const Greenhouse(),
  String at = '/',
}) => show(tester, module: module, at: at);
