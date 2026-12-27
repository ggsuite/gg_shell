// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

void main() => runApp(
  ShellApp(
    runtime: ShellRuntime(const GardenModule()),
    look: const PlainLook(),
    title: 'Garden',
  ),
);

// #############################################################################
/// An app: it describes its places and controls, and draws nothing.
///
/// It shows the three things that come from below:
///
/// - the tools, a sheet over the beds. Closing it keeps every change
/// - the page with all steps of the workflow, a tap on the subtitle opens it
/// - the dialog for a new plant, which the workflow opens over itself
class GardenModule extends AppModule {
  /// Constructor
  const GardenModule();

  @override
  String get key => 'garden';

  @override
  Tree<Json> buildUiTree() => Ui.app(
    key,
    label: 'Garden',
    children: [
      Ui.page(
        'beds',
        label: 'Beds',
        undo: true,
        values: {'water': 30},
        rents: rent(toolbar: ['undo', 'redo']),
        children: [
          Ui.number(
            'water',
            label: 'Water',
            value: '#water',
            min: 0,
            max: 100,
            step: 10,
          ),
          Ui.toggle('mulch', label: 'Mulch', value: '#mulch'),
          Ui.trigger('openTools', label: 'Tools', action: 'openTools'),
          Ui.sheet(
            'tools',
            label: 'Tools',
            children: [
              Ui.page(
                'shed',
                label: 'Shed',
                children: [
                  Ui.toggle('rake', label: 'Rake', value: '#rake'),
                  Ui.toggle('spade', label: 'Spade', value: '#spade'),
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
        values: {'plant': 'rose', 'days': 3},
        children: [
          Ui.workflow(
            'season',
            label: 'Season',
            steps: [
              Ui.step(
                'plant',
                label: 'Plant',
                help: 'What shall grow?',
                children: [
                  Ui.element('chosen', label: 'Choose a plant'),
                  Ui.trigger('new', label: 'New plant', action: 'newPlant'),
                ],
              ),
              Ui.step(
                'days',
                label: 'Days',
                help: 'How often do you water it?',
                children: [
                  Ui.number(
                    'days',
                    label: 'Days',
                    value: '#days',
                    min: 1,
                    max: 7,
                  ),
                ],
              ),
              Ui.step('check', label: 'Check', help: 'Is all of it right?'),
            ],
          ),
        ],
      ),
      // It hangs on the app, so every place can open the dialog in it
      Ui.sheet(
        'plants',
        label: 'Plants',
        children: [
          Ui.dialog(
            'plant',
            label: 'New plant',
            values: {'isTall': false},
            onConfirm: 'nameOfPlant',
            children: [Ui.toggle('tall', label: 'Tall', value: '#isTall')],
          ),
        ],
      ),
    ],
  );

  // ...........................................................................
  @override
  Map<String, ShellAction> get actions => {
    'openTools': ShellAction(
      icon: 'chevronLeft',
      label: 'Tools',
      run: (c) => c.shell.navigate('/beds/tools'),
    ),
    // The workflow stays below the dialog, and gets what it hands back
    'newPlant': ShellAction(
      icon: 'check',
      label: 'New plant',
      run: (c) => c.shell.openFlow(
        c.shell.tree.childByPath('/plants/plant'),
        onResult: (name) => c.place.set('/plan/#values/plant', name! as String),
      ),
    ),
    'nameOfPlant': ShellAction(
      icon: 'check',
      label: 'Take it',
      run: (c) => UiFlow(c.place).result = c.place.get<bool>('#values/isTall')
          ? 'sunflower'
          : 'daisy',
    ),
  };
}

// #############################################################################
/// A look: it draws the frame, the places and the controls with plain widgets
class PlainLook extends ShellLook {
  /// Constructor
  const PlainLook();

  static const _style = TextStyle(color: Color(0xFFFFFFFF), fontSize: 14);

  // ...........................................................................
  @override
  Widget buildApp(BuildContext context, ShellRouting routing) =>
      WidgetsApp.router(
        title: routing.title,
        color: backgroundOf(context),
        textStyle: _style,
        routerDelegate: routing.delegate,
        routeInformationParser: routing.parser,
      );

  // ...........................................................................
  /// The frame: title and subtitle between the corner buttons, then the pages
  @override
  Widget buildFrame(BuildContext context, Widget pages) => ColoredBox(
    color: backgroundOf(context),
    child: DefaultTextStyle(
      style: _style,
      child: Column(
        children: [
          Row(
            children: [
              _button(UiSlot.navLeft),
              Expanded(
                child: ShellNodeBuilder<Object?>(
                  path: 'slots/title',
                  builder: (_, title) => Text('$title'),
                ),
              ),
              ShellNodeBuilder<Object?>(
                path: 'slots/subtitle',
                builder: (_, subtitle) => _subtitle(subtitle as Json?),
              ),
              ShellNodeBuilder<Object?>(
                path: 'slots/toolbar',
                builder: (_, actions) => Row(
                  children: [
                    for (final action in (actions! as List).cast<Json>())
                      _action(action),
                  ],
                ),
              ),
              _button(UiSlot.navRight),
            ],
          ),
          Expanded(child: pages),
        ],
      ),
    ),
  );

  // ...........................................................................
  /// A place: its controls, and the places that can be opened from it
  @override
  Widget buildPlace(BuildContext context, Tree<Json> place) => Align(
    alignment: Alignment.topLeft,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final element in elementsOf(place)) ElementControl(element),
        for (final child in place.children)
          if (UiNode(child).isPage)
            GestureDetector(
              onTap: () => context.runtime.shell.navigate(child.path),
              child: Text('> ${context.text(UiNode(child).label)}'),
            ),
      ],
    ),
  );

  // ...........................................................................
  @override
  Color backgroundOf(BuildContext context) => const Color(0xFF204020);

  // ...........................................................................
  @override
  Map<String, ControlBuilder> get controls => {
    UiControl.label: (_, control) => Text(control.label),
    UiControl.toggle: (_, control) => GestureDetector(
      onTap: () => control.set(control.value != true),
      child: Text('${control.label}: ${control.value == true ? 'on' : 'off'}'),
    ),
    UiControl.number: (_, control) => GestureDetector(
      onTap: () => control.set((control.value! as num) + control.step),
      child: Text('${control.label}: ${control.value}'),
    ),
    UiControl.trigger: (_, control) => Text(control.label),
  };

  // ...........................................................................
  @override
  Map<String, ShellIconBuilder> get icons => {
    for (final MapEntry(:key, :value) in const {
      'arrowLeft': '←',
      'arrowRight': '→',
      'check': '✓',
      'chevronLeft': '‹',
      'redo2': '↷',
      'search': '?',
      'sparkles': '*',
      'undo2': '↶',
      'x': '×',
    }.entries)
      key: (_, size, color) => Text(
        value,
        style: TextStyle(fontSize: size, color: color),
      ),
  };

  // ...........................................................................
  /// The one of a workflow opens the page with all steps
  Widget _subtitle(Json? subtitle) {
    final text = Text(subtitle?['text'] as String? ?? '');
    final action = subtitle?['action'] as Json?;
    return action == null
        ? text
        : ShellActionTarget(action: action, child: text);
  }

  // ...........................................................................
  Widget _button(String slot) => ShellNodeBuilder<Object?>(
    path: 'slots/$slot',
    builder: (_, action) =>
        action == null ? const SizedBox(width: 40) : _action(action as Json),
  );

  // ...........................................................................
  Widget _action(Json action) => ShellActionTarget(
    action: action,
    child: SizedBox(
      width: 40,
      height: 40,
      child: Center(child: ShellIcon(action['icon'] as String)),
    ),
  );
}
