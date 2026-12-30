// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:gg_router/gg_router.dart';
import 'package:gg_shell_core/gg_shell_core.dart';

import 'place_page.dart';
import 'shell_scope.dart';

// #############################################################################
/// Shows the pages of a region with the transitions of the shell, and the
/// sheets hanging on them
class ShellOutlet extends StatelessWidget {
  /// Constructor
  /// - [onMovingChange] Is called with true when pages start to move, and with
  ///   false when all have come to rest
  const ShellOutlet({super.key, required this.node, this.onMovingChange});

  /// The root node of the region
  final GgRouteTreeNode node;

  /// Is called when pages start to move and when all have come to rest
  final void Function(bool isMoving)? onMovingChange;

  /// How long every move takes
  static const duration = Duration(milliseconds: 340);

  /// How a move speeds up and slows down
  static const curve = Cubic(0.32, 0.72, 0, 1);

  // ...........................................................................
  @override
  Widget build(BuildContext context) {
    final activity = context.runtime.activity;
    return ShellSheets(
      node: node,
      child: GgRouteOutlet(
        node: node,
        duration: duration,
        curve: curve,
        builder: (context, node) => PlacePage(node.tree),
        layerTransition: moveLayer,
        coversBelow: (node) => !UiNode(node.tree).showsBehind,
        onMovingChange: (isMoving) {
          activity.setMoving(node, isMoving);
          onMovingChange?.call(isMoving);
        },
      ),
    );
  }

  // ...........................................................................
  /// Shows a child workflow or an overlay the way it says itself: it comes
  /// from below, from the top, or is there at once. It is the
  /// `layerTransition` of an outlet, also of one of your own.
  static Widget moveLayer(
    BuildContext context,
    GgRouteTransition transition,
    Widget child,
  ) => switch (UiNode(transition.node.tree)) {
    UiNode(comesInPlace: true) => _showAtOnce(transition, child),
    UiNode(comesFromTop: true) => GgRouteOutlet.slideFromTop(
      context,
      transition,
      child,
    ),
    _ => GgRouteOutlet.slideFromBottom(context, transition, child),
  };

  // ...........................................................................
  /// The layer is there from the first frame on, and gone with the first one
  /// after it was closed
  static Widget _showAtOnce(GgRouteTransition transition, Widget child) =>
      AnimatedBuilder(
        animation: transition.entering,
        builder: (context, child) => Offstage(
          offstage: transition.entering.status == AnimationStatus.reverse,
          child: child,
        ),
        child: child,
      );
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
/// Shows [child], and over it the sheets of a region while they are open. The
/// sheets come from below and stay within the space of the region.
///
/// A [ShellOutlet] does it on its own. Put this widget around an outlet of your
/// own.
class ShellSheets extends StatefulWidget {
  /// Constructor
  /// - [node] The root node of the region
  /// - [child] Shows the pages of the region
  const ShellSheets({super.key, required this.node, required this.child});

  /// The root node of the region
  final GgRouteTreeNode node;

  /// Shows the pages of the region
  final Widget child;

  @override
  State<ShellSheets> createState() => _ShellSheetsState();
}

// #############################################################################
/// A sheet on the screen
class _Sheet {
  _Sheet(this.region, {required this.comesWithPlace});

  final GgRouteTreeNode region;

  /// Was the sheet opened together with the place it hangs on?
  final bool comesWithPlace;

  /// Is there something of it to be seen?
  bool isVisible = false;

  /// How deep the place lies the sheet hangs on
  int get depth => region.owner!.pathSegments.length;
}

// #############################################################################
class _ShellSheetsState extends State<ShellSheets> {
  StreamSubscription<void>? _changes;

  /// The sheets of the places that are shown, the lowest first. One whose place
  /// was left stays until it is out of the screen.
  List<_Sheet> _sheets = const [];

  /// The sheets that are open and let nothing through
  Set<GgRouteTreeNode> _covering = const {};

  // ...........................................................................
  @override
  void initState() {
    super.initState();
    _start();
  }

  // ...........................................................................
  @override
  void didUpdateWidget(ShellSheets oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.node, oldWidget.node)) {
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
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ShellCovered(isCovered: _covering.isNotEmpty, child: widget.child),
      for (final (index, sheet) in _sheets.indexed)
        ShellCovered(
          key: ValueKey(sheet.region),
          isCovered: _sheets
              .skip(index + 1)
              .any((e) => _covering.contains(e.region)),
          child: _SlideIn(
            isMoving: sheet.comesWithPlace,
            child: ShellOutlet(
              node: sheet.region,
              onMovingChange: (isMoving) => _onMoving(sheet, isMoving),
            ),
          ),
        ),
    ],
  );

  // ######################
  // Private
  // ######################

  // ...........................................................................
  void _start() {
    unawaited(_changes?.cancel());
    _changes = widget.node.onChange.listen((_) => _onChange());
    _sheets = const [];
    _update(isFirst: true);
  }

  // ...........................................................................
  void _onChange() {
    if (_update(isFirst: false)) {
      setState(() {});
    }
  }

  // ...........................................................................
  /// Brings the sheets in line with the position. Returns false if nothing has
  /// changed.
  bool _update({required bool isFirst}) {
    final here = [
      for (final place in [widget.node, ...widget.node.stagedDescendants])
        for (final region in place.regions)
          if (UiNode(region.tree).isSheet) region,
    ];
    final known = {for (final sheet in _sheets) sheet.region: sheet};
    final sheets = [
      for (final sheet in _sheets)
        if (!here.contains(sheet.region) && _isLeaving(sheet)) sheet,
      for (final region in here)
        known[region] ??
            _Sheet(region, comesWithPlace: !isFirst && region.isOpen),
    ]..sort((a, b) => b.depth.compareTo(a.depth));
    for (final sheet in sheets) {
      sheet.isVisible = sheet.isVisible || sheet.region.isOpen;
    }

    final covering = {
      for (final region in here)
        if (region.isOpen && region.layers.any(ShellCovered.isCause)) region,
    };
    final isSame =
        listEquals(sheets, _sheets) && setEquals(covering, _covering);
    _sheets = sheets;
    _covering = covering;
    return !isSame;
  }

  // ...........................................................................
  /// A sheet closed together with its place still has to move out
  static bool _isLeaving(_Sheet sheet) =>
      sheet.isVisible && !sheet.region.isDisposed && !sheet.region.isOpen;

  // ...........................................................................
  void _onMoving(_Sheet sheet, bool isMoving) {
    if (!isMoving && !sheet.region.isOpen) {
      sheet.isVisible = false;
      if (mounted) {
        _onChange();
      }
    }
  }
}

// #############################################################################
/// Lets a sheet come from below that was opened together with its place. The
/// outlet of the sheet would show it at once, for it was not there before.
class _SlideIn extends StatefulWidget {
  const _SlideIn({required this.isMoving, required this.child});

  /// False for a sheet that comes on its own
  final bool isMoving;

  final Widget child;

  @override
  State<_SlideIn> createState() => _SlideInState();
}

class _SlideInState extends State<_SlideIn>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: ShellOutlet.duration,
    value: widget.isMoving ? 0 : 1,
  );

  late final _offset = _controller.drive(
    Tween(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).chain(CurveTween(curve: ShellOutlet.curve)),
  );

  // ...........................................................................
  @override
  void initState() {
    super.initState();
    if (widget.isMoving) {
      unawaited(_controller.forward());
    }
  }

  // ...........................................................................
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ...........................................................................
  @override
  Widget build(BuildContext context) => ClipRect(
    child: SlideTransition(position: _offset, child: widget.child),
  );
}

// #############################################################################
/// Takes what lies below an overlay or a sheet out of use. It remains visible
/// while that moves, but is neither read out nor reached by the keyboard.
class ShellCovered extends StatelessWidget {
  /// Constructor
  const ShellCovered({super.key, required this.isCovered, required this.child});

  /// Does something lie over [child]?
  final bool isCovered;

  /// What is below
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

  // ...........................................................................
  /// Does a [layer] take what is below out of use?
  static bool isCause(GgRouteLayer layer) =>
      !UiNode(layer.page.tree).showsBehind;
}
