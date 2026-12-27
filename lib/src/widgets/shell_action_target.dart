// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';

import 'shell_scope.dart';
import 'shell_target.dart';

// #############################################################################
/// Runs an action when it is tapped. When the action is not possible right
/// now, it says why.
class ShellActionTarget extends StatelessWidget {
  /// Constructor
  /// - [action] The action as the shell describes it
  /// - [value] What a screen reader says after the name of the action
  /// - [hintInset] How much of the widget is empty at its edges. The reason
  ///   points at what is left.
  const ShellActionTarget({
    super.key,
    required this.action,
    this.value,
    required this.child,
    this.hintInset = EdgeInsets.zero,
  });

  /// The action as the shell describes it
  final Json action;

  /// What a screen reader says after the name of the action
  final String? value;

  /// How much of the widget is empty at its edges
  final EdgeInsets hintInset;

  /// What is shown
  final Widget child;

  // ...........................................................................
  @override
  Widget build(BuildContext context) => ShellTarget(
    label: action['label'] as String,
    value: value,
    isEnabled: action['isEnabled'] == true,
    reason: action['reason'] as String?,
    hintInset: hintInset,
    onTap: () {
      final shell = context.runtime.shell;
      final place = shell.tree.childByPathOrNull(action['place'] as String);
      shell.run(action['action'] as String, place: place);
    },
    child: child,
  );
}
