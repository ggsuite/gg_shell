// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/shell_runtime.dart';
import 'shell_hints.dart';
import 'shell_look.dart';
import 'shell_pages.dart';
import 'shell_scope.dart';

// #############################################################################
/// A shell without a router around it: the frame of its look with the pages,
/// what they need from the context, and the escape key.
class ShellBody extends StatefulWidget {
  /// Constructor
  /// - [autofocus] Does the shell take the focus when it appears?
  const ShellBody({
    super.key,
    required this.runtime,
    required this.look,
    this.autofocus = false,
    this.wrap,
  });

  /// The app and everything it needs
  final ShellRuntime runtime;

  /// How the shell looks
  final ShellLook look;

  /// Does the shell take the focus when it appears?
  final bool autofocus;

  /// Is put around the frame
  final Widget Function(BuildContext context, Widget screen)? wrap;

  @override
  State<ShellBody> createState() => _ShellBodyState();
}

// #############################################################################
class _ShellBodyState extends State<ShellBody> {
  final _hints = ShellHints();
  final _focus = FocusScopeNode();

  // ...........................................................................
  @override
  void dispose() {
    _hints.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ...........................................................................
  @override
  Widget build(BuildContext context) => _scope(
    languages: widget.runtime.shell.languages,
    child: ShellNodeBuilder<List<String>>(
      path: 'languages',
      builder: (context, languages) => _scope(
        languages: languages,
        child: Builder(
          builder: (context) =>
              widget.look.buildTheme(context, Builder(builder: _buildScreen)),
        ),
      ),
    ),
  );

  // ...........................................................................
  Widget _scope({required List<String> languages, required Widget child}) =>
      ShellScope(
        runtime: widget.runtime,
        look: widget.look,
        languages: languages,
        hints: _hints,
        child: child,
      );

  // ...........................................................................
  Widget _buildScreen(BuildContext context) {
    final screen = _escapable(
      Builder(
        builder: (context) =>
            widget.look.buildFrame(context, const ShellPages()),
      ),
    );
    return widget.wrap?.call(context, screen) ?? screen;
  }

  // ...........................................................................
  /// Takes away what lies on top: a hint first, then what the shell knows
  void _escape() {
    if (!_hints.closeTopmost()) {
      widget.runtime.shell.escape();
    }
  }

  // ...........................................................................
  /// The escape key is an intent like in every Flutter app. So a text field
  /// or a popover that has the focus gets it first, and it is handled once.
  /// It reaches the shell that has the focus, and touching one gives it the
  /// focus.
  Widget _escapable(Widget child) => Shortcuts(
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
    },
    child: Actions(
      actions: {
        DismissIntent: CallbackAction<DismissIntent>(
          onInvoke: (_) => _escape(),
        ),
      },
      child: FocusScope(
        node: _focus,
        autofocus: widget.autofocus,
        child: Listener(
          onPointerDown: (_) {
            if (!_focus.hasFocus) {
              _focus.requestFocus();
            }
          },
          child: child,
        ),
      ),
    ),
  );
}
