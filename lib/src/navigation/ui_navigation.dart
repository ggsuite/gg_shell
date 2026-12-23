// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_router/gg_router.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

// .............................................................................
/// Tells the router how to read the UI tree
final uiRouteScheme = GgRouteScheme(
  roleOf: (node) => switch (UiNode(node).kind) {
    UiKind.region => GgRouteRole.region,
    UiKind.element || UiKind.data => GgRouteRole.none,
    UiKind.step => isStepVisible(node) ? GgRouteRole.route : GgRouteRole.none,
    _ => GgRouteRole.route,
  },
  segmentOf: (node) => GgRouteScheme.kebabCase(node.key),
  isPage: (node) => UiNode(node).isPage,
  isLayer: (node) => UiNode(node).isModal || UiNode(node).isOverlay,
  addsHistoryEntry: (region) => region.data[UiKey.keepsHistory] != false,
);

// #############################################################################
/// Moves the user within the UI tree with the help of the router
class UiNavigation extends UiPosition {
  /// Constructor
  /// - [root] The root node of the router for the UI tree
  UiNavigation(this.root) : super(root.tree) {
    root.errorHandler = _errors.add;
  }

  /// The root node of the router
  final GgRouteTreeNode root;

  // ...........................................................................
  @override
  Uri get uri => root.uri;

  // ...........................................................................
  @override
  bool openUri(Uri uri) {
    final before = root.uri;
    _errors.clear();
    root.navigateToUri(uri);
    if (_errors.isEmpty) {
      return true;
    }

    // A link that leads nowhere must not take the user half the way
    root.navigateToUri(before);
    _errors.clear();
    return false;
  }

  // ...........................................................................
  @override
  void open(Tree<Json> node) {
    root.navigateToTree(node);

    // Who opens a place wants to see it. So no overlay may cover it.
    final path = UiNode(node).upwards.toList();
    for (final region in root.activeRegions) {
      if (UiNode(region.tree).isOverlay && !path.contains(region.tree)) {
        region.close();
      }
    }
  }

  // ...........................................................................
  @override
  void close(Tree<Json> node) {
    final region = UiNode(node).upwards
        .where((e) => UiNode(e).kind == UiKind.region)
        .firstOrNull;
    for (final active in root.activeRegions) {
      if (identical(active.tree, region)) {
        active.close();
      }
    }
  }

  // ######################
  // Private
  // ######################

  final List<GgRouteTreeNodeError> _errors = [];
}
