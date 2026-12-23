// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_router/gg_router.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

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
          builder: (context, positions) => _Covered(
            isCovered: route.regions.any(
              (e) =>
                  UiNode(e.tree).isOverlay &&
                  (positions! as Map).containsKey(e.regionName) &&
                  e.layers.any(_covers),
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

  // ...........................................................................
  static bool _covers(GgRouteLayer layer) =>
      !UiNode(layer.page.tree).showsBehind;
}

// #############################################################################
/// Takes what lies below an overlay out of use. It remains visible while the
/// overlay moves, but is neither read out nor reached by the keyboard.
class _Covered extends StatelessWidget {
  const _Covered({required this.isCovered, required this.child});

  final bool isCovered;
  final Widget child;

  // ...........................................................................
  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: isCovered,
    child: ExcludeSemantics(
      excluding: isCovered,
      child: ExcludeFocus(excluding: isCovered, child: child),
    ),
  );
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
    final view = context.runtime.views[UiNode(place).view];
    final page =
        view?.call(context, place) ?? context.look.buildPlace(context, place);

    // Where nothing is drawn, a touch goes on to what is behind
    return UiNode(place).showsBehind
        ? page
        : ColoredBox(color: context.look.backgroundOf(context), child: page);
  }
}

// #############################################################################
/// Shows the pages of a region hanging on the place this widget belongs to
class RegionOutlet extends StatelessWidget {
  /// Constructor
  /// - [region] The key of the region
  const RegionOutlet(this.region, {super.key});

  /// The key of the region
  final String region;

  // ...........................................................................
  @override
  Widget build(BuildContext context) {
    final node = GgRouter.of(context).node.regions
        .firstWhere((e) => e.tree.key == region);
    return ShellOutlet(node: node);
  }
}

// #############################################################################
/// Shows the pages of a region with the transitions of the shell
class ShellOutlet extends StatelessWidget {
  /// Constructor
  const ShellOutlet({super.key, required this.node});

  /// The root node of the region
  final GgRouteTreeNode node;

  // ...........................................................................
  @override
  Widget build(BuildContext context) {
    final activity = context.runtime.activity;
    return GgRouteOutlet(
      node: node,
      builder: (context, node) => PlacePage(node.tree),
      layerTransition: _slideLayer,
      coversBelow: (node) => !UiNode(node.tree).showsBehind,
      onMovingChange: (isMoving) => activity.setMoving(node, isMoving),
    );
  }

  // ...........................................................................
  /// A child workflow or an overlay says itself where it comes from
  static Widget _slideLayer(
    BuildContext context,
    GgRouteTransition transition,
    Widget child,
  ) => UiNode(transition.node.tree).comesFromTop
      ? GgRouteOutlet.slideFromTop(context, transition, child)
      : GgRouteOutlet.slideFromBottom(context, transition, child);
}
