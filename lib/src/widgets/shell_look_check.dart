// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';

import '../app/shell_runtime.dart';
import 'shell_look.dart';

// .............................................................................
/// Finds icons and controls that neither the [look] nor an app can draw. Run
/// it in a test of every app.
List<String> missingInLook(ShellRuntime runtime, ShellLook look) {
  bool hasIcon(String id) =>
      runtime.icons.containsKey(id) || look.icons.containsKey(id);
  bool hasControl(String kind) =>
      runtime.controls.containsKey(kind) || look.controls.containsKey(kind);

  return [
    for (final MapEntry(key: id, value: action)
        in runtime.shell.actions.entries)
      if (!hasIcon(action.icon))
        'action $id: there is no icon "${action.icon}"',
    for (final node in runtime.tree.lsNodes()) ...[
      for (final id in _iconsOf(node.data))
        if (!hasIcon(id)) '${node.path}: there is no icon "$id"',
      if (UiNode(node).kind == UiKind.element)
        if (node.data[UiKey.control] ?? UiControl.label case final String kind)
          if (!hasControl(kind)) '${node.path}: nothing draws a "$kind"',
    ],
  ];
}

// .............................................................................
/// The icons a node names: its own one, and those of its tile and buttons
Iterable<String> _iconsOf(Json data) sync* {
  for (final value in [
    data[UiSlot.icon],
    for (final key in [UiKey.tile, UiSlot.navLeft, UiSlot.navRight])
      if (data[key] case {UiKey.icon: final Object icon}) icon,
  ]) {
    if (value is String) {
      yield value;
    }
  }
}
