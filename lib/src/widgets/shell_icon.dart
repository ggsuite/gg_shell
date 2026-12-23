// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';

import 'shell_scope.dart';

// #############################################################################
/// Shows an icon by its id. The icons of the apps come first, then the ones of
/// the look. An id nobody knows is shown as text.
class ShellIcon extends StatelessWidget {
  /// Constructor
  const ShellIcon(this.id, {super.key, this.size = 20, this.color});

  /// The id of the icon
  final String id;

  /// The size of the icon
  final double size;

  /// The color of the icon
  final Color? color;

  // ...........................................................................
  @override
  Widget build(BuildContext context) {
    final icon = context.runtime.icons[id] ?? context.look.icons[id];
    return icon?.call(context, size, color) ??
        Text(
          id,
          style: TextStyle(
            fontSize: size * 0.65,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        );
  }
}
