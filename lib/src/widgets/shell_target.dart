// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:async';

import 'package:flutter/widgets.dart';

import 'shell_hints.dart';
import 'shell_scope.dart';

// #############################################################################
/// Does something when it is tapped. When that is not possible right now, it
/// says why.
class ShellTarget extends StatefulWidget {
  /// Constructor
  /// - [label] and [value] What a screen reader says: the name, and what is to
  ///   be said about it
  /// - [reason] Why a tap is not possible right now
  /// - [hintInset] How much of the widget is empty at its edges. The reason
  ///   points at what is left.
  const ShellTarget({
    super.key,
    required this.label,
    this.value,
    this.isEnabled = true,
    this.isSelected,
    this.reason,
    this.hintInset = EdgeInsets.zero,
    required this.onTap,
    required this.child,
  });

  /// The name for a screen reader
  final String label;

  /// What a screen reader says after the name
  final String? value;

  /// Is a tap possible right now?
  final bool isEnabled;

  /// Is it the one of several the user is at? Null if there is no such thing.
  final bool? isSelected;

  /// Why a tap is not possible right now
  final String? reason;

  /// How much of the widget is empty at its edges
  final EdgeInsets hintInset;

  /// Does it
  final VoidCallback onTap;

  /// What is shown
  final Widget child;

  @override
  State<ShellTarget> createState() => _ShellTargetState();
}

// #############################################################################
class _ShellTargetState extends State<ShellTarget> {
  ShellHints? _hints;

  // ...........................................................................
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hints = context.hints;
  }

  // ...........................................................................
  @override
  void didUpdateWidget(ShellTarget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // A reason that does not hold anymore must not stay
    if (widget.reason != oldWidget.reason) {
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
  void _tap() {
    if (widget.isEnabled) {
      widget.onTap();
    } else {
      _hints?.toggle(
        ShellHint(
          text: widget.reason ?? '',
          target: context,
          inset: widget.hintInset,
        ),
      );
    }
  }

  // ...........................................................................
  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    value: widget.value,
    // Nobody has to tap it to hear why it cannot be used
    hint: widget.isEnabled ? null : widget.reason,
    button: true,
    enabled: widget.isEnabled,
    selected: widget.isSelected,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: widget.child,
    ),
  );
}
