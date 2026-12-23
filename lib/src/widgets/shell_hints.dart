// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';

// #############################################################################
/// A hint that is shown at a widget
class ShellHint {
  /// Constructor
  /// - [text] What the hint says
  /// - [target] The widget the hint belongs to
  /// - [inset] How much of the widget is empty at its edges. The arrow points
  ///   at what is left.
  const ShellHint({
    required this.text,
    required this.target,
    this.inset = EdgeInsets.zero,
  });

  /// What the hint says
  final String text;

  /// The widget the hint belongs to
  final BuildContext target;

  /// How much of the widget is empty at its edges
  final EdgeInsets inset;
}

// #############################################################################
/// The hint lying over the screen for a moment, e.g. the reason why a button
/// cannot be used. There is one at a time. A tap anywhere takes it away, and
/// so does the escape key, before it leaves a place.
class ShellHints extends ChangeNotifier {
  /// The hint that is shown, or null
  ShellHint? get hint => _hint;
  ShellHint? _hint;

  // ...........................................................................
  /// Shows a hint. If its widget shows one already, that one is closed.
  void toggle(ShellHint hint) =>
      _set(identical(_hint?.target, hint.target) ? null : hint);

  // ...........................................................................
  /// Closes the hint.
  /// - [of] Closes it only if it belongs to this widget
  void close({BuildContext? of}) {
    if (of == null || identical(_hint?.target, of)) {
      _set(null);
    }
  }

  // ...........................................................................
  /// Closes the hint that is shown. Returns false if there is none.
  bool closeTopmost() {
    final isShown = _hint != null;
    _set(null);
    return isShown;
  }

  // ...........................................................................
  void _set(ShellHint? hint) {
    // A widget may close its hint after the screen is gone
    if (!_isDisposed && !identical(hint, _hint)) {
      _hint = hint;
      notifyListeners();
    }
  }

  bool _isDisposed = false;

  // ...........................................................................
  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
