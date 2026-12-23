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
/// An app: it describes its places and controls, and draws nothing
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
        ],
      ),
    ],
  );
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
  /// The frame: the title between the corner buttons, then the pages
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
