// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

import '../app/shell_control.dart';
import 'help_target.dart';
import 'shell_action_target.dart';
import 'shell_scope.dart';

// #############################################################################
/// A control that is completely described by its element in the UI tree.
///
/// The look draws it, or the app that brings the kind. A kind nobody can draw
/// is shown by its name, so that it is noticed.
class ElementControl extends StatelessWidget {
  /// Constructor
  const ElementControl(this.element, {super.key});

  /// The element
  final Tree<Json> element;

  // ...........................................................................
  @override
  Widget build(BuildContext context) {
    final value = UiValue(element);

    return value.control == UiControl.trigger
        ? ElementAction(element, builder: _draw)
        : HelpTarget(
            node: element,
            child: TreeBuilder<(Object?, Tree<Json>?, bool)>(
              read: () => (value.value, value.inheritedFrom, value.isOwn),
              builder: (context, _) => _draw(
                context,
                ShellControl(shell: context.runtime.shell, element: element),
              ),
            ),
          );
  }

  // ...........................................................................
  static Widget _draw(BuildContext context, ShellControl control) {
    final builder =
        context.look.controls[control.kind] ??
        context.runtime.controls[control.kind]?.builder;
    return builder?.call(context, control) ?? Text('⚠ ${control.kind}');
  }
}

// #############################################################################
/// A trigger, drawn by [builder].
///
/// A tap runs its action, or says why it is not possible right now. The
/// builder is called again whenever that may have changed.
class ElementAction extends StatelessWidget {
  /// Constructor
  const ElementAction(this.element, {super.key, required this.builder});

  /// The element
  final Tree<Json> element;

  /// Draws the button, see [ShellControl.action]
  final ControlBuilder builder;

  // ...........................................................................
  @override
  Widget build(BuildContext context) => HelpTarget(
    node: element,
    child: ShellNodeBuilder<Object?>(
      // Whether an action is possible can change with anything
      path: 'screen',
      builder: (context, _) {
        final control = ShellControl(
          shell: context.runtime.shell,
          element: element,
        );
        return ShellActionTarget(
          action: control.action,
          child: builder(context, control),
        );
      },
    ),
  );
}
