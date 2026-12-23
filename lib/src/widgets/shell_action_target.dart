// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';

import 'shell_hints.dart';
import 'shell_scope.dart';

// #############################################################################
/// Runs an action when it is tapped. When the action is not possible right
/// now, it says why.
class ShellActionTarget extends StatefulWidget {
  /// Constructor
  /// - [action] The action as the shell describes it
  /// - [hintInset] How much of the widget is empty at its edges. The reason
  ///   points at what is left.
  const ShellActionTarget({
    super.key,
    required this.action,
    required this.child,
    this.hintInset = EdgeInsets.zero,
  });

  /// The action as the shell describes it
  final Json action;

  /// How much of the widget is empty at its edges
  final EdgeInsets hintInset;

  /// What is shown
  final Widget child;

  @override
  State<ShellActionTarget> createState() => _ShellActionTargetState();
}

class _ShellActionTargetState extends State<ShellActionTarget> {
  ShellHints? _hints;

  // ...........................................................................
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hints = context.hints;
  }

  // ...........................................................................
  @override
  void didUpdateWidget(ShellActionTarget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // A reason that does not hold anymore must not stay
    if (widget.action['reason'] != oldWidget.action['reason']) {
      _closeReason();
    }
  }

  // ...........................................................................
  @override
  void dispose() {
    _closeReason();
    super.dispose();
  }

  // ...........................................................................
  /// Listeners must not be told while widgets are being built or removed
  void _closeReason() {
    final hints = _hints;
    final target = context;
    if (identical(hints?.hint?.target, target)) {
      scheduleMicrotask(() => hints?.close(of: target));
    }
  }

  // ...........................................................................
  void _run() {
    final shell = context.runtime.shell;
    final place = shell.tree.childByPathOrNull(
      widget.action['place'] as String,
    );
    if (widget.action['isEnabled'] == true) {
      shell.run(widget.action['action'] as String, place: place);
    } else {
      _hints?.toggle(
        ShellHint(
          text: widget.action['reason'] as String? ?? '',
          target: context,
          inset: widget.hintInset,
        ),
      );
    }
  }

  // ...........................................................................
  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.action['label'] as String,
    button: true,
    enabled: widget.action['isEnabled'] == true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _run,
      child: widget.child,
    ),
  );
}
