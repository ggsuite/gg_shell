// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

import 'shell_scope.dart';
import 'shell_steps.dart';

// #############################################################################
/// Shows a place: with the widget its app has for it, else as the look shows
/// places.
class PlacePage extends StatelessWidget {
  /// Constructor
  const PlacePage(this.place, {super.key});

  /// The place
  final Tree<Json> place;

  // ...........................................................................
  @override
  Widget build(BuildContext context) {
    final id = UiNode(place).view;
    final view = context.runtime.views[id];
    final page =
        view?.call(context, place) ??
        (id == StepsPage.view
            ? ShellStepsPage(place)
            : context.look.buildPlace(context, place));

    // Where nothing is drawn, a touch goes on to what is behind
    return UiNode(place).showsBehind
        ? page
        : ColoredBox(color: context.look.backgroundOf(context), child: page);
  }
}
