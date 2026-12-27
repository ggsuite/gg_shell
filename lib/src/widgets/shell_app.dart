// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_router/gg_router.dart';

import '../app/shell_runtime.dart';
import 'shell_back.dart';
import 'shell_body.dart';
import 'shell_look.dart';
import 'shell_storage.dart';

// #############################################################################
/// Runs a shell as the whole app. The position is the address of the platform,
/// and the back button of a phone goes back in the shell.
class ShellApp extends StatefulWidget {
  /// Constructor
  /// - [runtime] The app and everything it needs. It must stay the same. Give
  ///   the widget another key to run another one.
  /// - [look] How the shell looks. It can be replaced while the app runs.
  /// - [title] The name of the app, e.g. for the title of the window
  /// - [storage] Keeps the position across restarts. Null forgets it.
  /// - [wrap] Is put around the screen, e.g. the picture of a phone
  const ShellApp({
    super.key,
    required this.runtime,
    required this.look,
    this.title = '',
    this.storage,
    this.wrap,
  });

  /// The app and everything it needs
  final ShellRuntime runtime;

  /// How the shell looks
  final ShellLook look;

  /// The name of the app
  final String title;

  /// Keeps the position across restarts
  final ShellStorage? storage;

  /// Is put around the screen
  final Widget Function(BuildContext context, Widget screen)? wrap;

  @override
  State<ShellApp> createState() => _ShellAppState();
}

// #############################################################################
class _ShellAppState extends State<ShellApp> {
  late final GgRouterDelegate _delegate;

  /// Must stay the same. With another one the router of Flutter forgets the
  /// address it is just about to open.
  final _parser = GgRouteInformationParser();

  // ...........................................................................
  @override
  void initState() {
    super.initState();
    final position = switch (widget.storage) {
      null => null,
      final storage => ShellPosition(storage, key: 'position'),
    };
    _delegate = GgRouterDelegate(
      root: widget.runtime.route,
      restoreState: position?.read,
      saveState: position?.write,
      child: const _AppBody(),
    );
  }

  // ...........................................................................
  @override
  void dispose() {
    _delegate.dispose();
    super.dispose();
  }

  // ...........................................................................
  @override
  Widget build(BuildContext context) => _AppSettings(
    app: widget,
    child: Builder(
      builder: (context) => widget.look.buildApp(
        context,
        ShellRouting(title: widget.title, delegate: _delegate, parser: _parser),
      ),
    ),
  );
}

// #############################################################################
/// Hands the settings of the app over to the body. The router keeps its child,
/// so another look would not reach it otherwise.
class _AppSettings extends InheritedWidget {
  const _AppSettings({required this.app, required super.child});

  final ShellApp app;

  @override
  bool updateShouldNotify(_AppSettings oldWidget) => app != oldWidget.app;
}

// #############################################################################
class _AppBody extends StatelessWidget {
  const _AppBody();

  @override
  Widget build(BuildContext context) {
    final app = context.dependOnInheritedWidgetOfExactType<_AppSettings>()!.app;
    return ShellBody(
      runtime: app.runtime,
      look: app.look,
      wrap: (context, screen) =>
          ShellBack(child: app.wrap?.call(context, screen) ?? screen),
      autofocus: true,
    );
  }
}
