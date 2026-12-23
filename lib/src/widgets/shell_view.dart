// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:gg_router/gg_router.dart';

import '../app/shell_runtime.dart';
import 'shell_body.dart';
import 'shell_look.dart';
import 'shell_storage.dart';

// #############################################################################
/// A shell as a view inside another app.
///
/// It owns neither the address of the platform nor its back button nor the
/// window. There may be several of them, each with a runtime of its own.
class ShellView extends StatefulWidget {
  /// Constructor
  /// - [runtime] The app and everything it needs
  /// - [look] How the shell looks
  /// - [name] What the position is saved under. Views that are saved need
  ///   different ones.
  /// - [storage] Keeps the position across restarts. Null forgets it.
  /// - [onUriChange] Is called with the position as a deep link whenever it
  ///   has changed. The app around decides what happens with it.
  /// - [autofocus] Does the shell take the focus when it appears? The one
  ///   with the focus gets the escape key.
  const ShellView({
    super.key,
    required this.runtime,
    required this.look,
    this.name = 'shell',
    this.storage,
    this.onUriChange,
    this.autofocus = false,
  });

  /// The app and everything it needs
  final ShellRuntime runtime;

  /// How the shell looks
  final ShellLook look;

  /// What the position is saved under
  final String name;

  /// Keeps the position across restarts
  final ShellStorage? storage;

  /// Is called with the position whenever it has changed
  final void Function(Uri uri)? onUriChange;

  /// Does the shell take the focus when it appears?
  final bool autofocus;

  @override
  State<ShellView> createState() => _ShellViewState();
}

// #############################################################################
class _ShellViewState extends State<ShellView> {
  StreamSubscription<void>? _changes;
  bool _isReady = false;
  Uri? _uri;

  GgRouteTreeNode get _route => widget.runtime.route;

  // ...........................................................................
  @override
  void initState() {
    super.initState();
    _start();
  }

  // ...........................................................................
  @override
  void didUpdateWidget(ShellView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.runtime, oldWidget.runtime)) {
      _start();
    }
  }

  // ...........................................................................
  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  // ...........................................................................
  @override
  Widget build(BuildContext context) => _isReady
      ? GgRouter.root(
          key: ObjectKey(widget.runtime),
          node: _route,
          child: Overlay.wrap(
            child: ShellBody(
              runtime: widget.runtime,
              look: widget.look,
              autofocus: widget.autofocus,
            ),
          ),
        )
      : const SizedBox();

  // ######################
  // Private
  // ######################

  // ...........................................................................
  ShellPosition? get _position => switch (widget.storage) {
    null => null,
    final storage => ShellPosition(storage, key: '${widget.name}.position'),
  };

  // ...........................................................................
  void _start() {
    unawaited(_changes?.cancel());
    if (_route.stagedChild == null) {
      _route.navigateTo('/');
    }

    final position = _position;
    _isReady = position == null;
    if (position == null) {
      _listen();
    } else {
      unawaited(_restore(position, widget.runtime));
    }
  }

  // ...........................................................................
  Future<void> _restore(ShellPosition position, ShellRuntime runtime) async {
    final saved = await position.read();
    if (!mounted || !identical(runtime, widget.runtime)) {
      return;
    }

    if (saved != null) {
      try {
        _route.json = saved;
      } catch (_) {
        // Whatever is wrong with it, the shell starts where it is
      }
    }
    setState(() => _isReady = true);
    _listen();
  }

  // ...........................................................................
  void _listen() {
    _uri = _route.uri;
    _changes = _route.onChange.listen((_) => _onChange());
  }

  // ...........................................................................
  void _onChange() {
    unawaited(_position?.write(_route.json));

    final uri = _route.uri;
    if (uri != _uri) {
      _uri = uri;
      widget.onUriChange?.call(uri);
    }
  }
}
