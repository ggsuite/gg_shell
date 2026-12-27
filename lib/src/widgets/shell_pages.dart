// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_router/gg_router.dart';
import 'package:gg_shell_core/gg_shell_core.dart';

import 'shell_outlet.dart';
import 'shell_scope.dart';

// #############################################################################
/// The pages: the main region, the overlays over it, and what was found. A
/// look puts its frame around them.
class ShellPages extends StatelessWidget {
  /// Constructor
  const ShellPages({super.key});

  // ...........................................................................
  @override
  Widget build(BuildContext context) {
    final route = context.runtime.route;
    return Stack(
      fit: StackFit.expand,
      children: [
        ShellNodeBuilder<Object?>(
          path: 'navigation/positions',
          builder: (context, positions) => ShellCovered(
            isCovered: route.regions.any(
              (e) =>
                  UiNode(e.tree).isOverlay &&
                  (positions! as Map).containsKey(e.regionName) &&
                  e.layers.any(ShellCovered.isCause),
            ),
            child: ShellOutlet(node: route),
          ),
        ),
        for (final region in route.regions)
          if (UiNode(region.tree).isOverlay)
            ShellOutlet(key: ValueKey(region.regionName), node: region),
        const _SearchResults(),
      ],
    );
  }
}

// #############################################################################
/// What was found, if the place renting the search has it shown by the shell
class _SearchResults extends StatelessWidget {
  const _SearchResults();

  // ...........................................................................
  @override
  Widget build(BuildContext context) => ShellNodeBuilder<Object?>(
    path: 'slots/search',
    builder: (context, search) {
      if (search is! Json || search['isOpen'] != true) {
        return const SizedBox();
      }

      final runtime = context.runtime;
      final results = runtime.searches[search['tenant']]?.results;
      final place = runtime.tree.childByPathOrNull(search['place'] as String);
      if (results == null || place == null) {
        return const SizedBox();
      }

      return StreamBuilder<String>(
        stream: runtime.query.stream,
        builder: (context, _) => runtime.query.value.trim().isEmpty
            ? const SizedBox()
            // What the hits cover must not be read out either
            : BlockSemantics(
                child: ColoredBox(
                  color: context.look.backgroundOf(context),
                  child: results(context, place, runtime.query.value),
                ),
              ),
      );
    },
  );
}
