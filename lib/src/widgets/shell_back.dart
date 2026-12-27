// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';

import 'shell_scope.dart';

// #############################################################################
/// Hands the back button and the back gesture of a phone over to the shell, and
/// tells the system whether there is something to go back from. Without that
/// the system closes the app.
///
/// What is within [child] is asked first, e.g. a navigator with a dialog.
class ShellBack extends StatelessWidget {
  /// Constructor
  const ShellBack({super.key, required this.child});

  /// The screen
  final Widget child;

  // ...........................................................................
  @override
  Widget build(BuildContext context) {
    // A look may use a router that knows no back button
    final dispatcher = Router.maybeOf(context)?.backButtonDispatcher;
    final screen = ShellNodeBuilder<bool>(
      path: 'navigation/canGoBack',
      builder: (context, canGoBack) =>
          _BackNotifier(canGoBack: canGoBack, child: child),
    );
    return dispatcher == null
        ? screen
        : BackButtonListener(
            onBackButtonPressed: () async => context.runtime.shell.back(),
            child: screen,
          );
  }
}

// #############################################################################
class _BackNotifier extends StatefulWidget {
  const _BackNotifier({required this.canGoBack, required this.child});

  final bool canGoBack;
  final Widget child;

  @override
  State<_BackNotifier> createState() => _BackNotifierState();
}

class _BackNotifierState extends State<_BackNotifier> {
  /// Can something within the screen go back?
  bool _canChildGoBack = false;

  // ...........................................................................
  @override
  void initState() {
    super.initState();
    _tell();
  }

  // ...........................................................................
  @override
  void didUpdateWidget(_BackNotifier oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.canGoBack != oldWidget.canGoBack) {
      _tell();
    }
  }

  // ...........................................................................
  /// Nobody must be told while widgets are being built
  void _tell() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) {
      NavigationNotification(canHandlePop: widget.canGoBack || _canChildGoBack)
          .dispatch(context);
    }
  });

  // ...........................................................................
  @override
  Widget build(BuildContext context) =>
      NotificationListener<NavigationNotification>(
        onNotification: (notification) {
          _canChildGoBack = notification.canHandlePop;
          _tell();
          return true;
        },
        child: widget.child,
      );
}
