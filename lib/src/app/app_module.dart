// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:supply_chain/supply_chain.dart';

import 'shell_control.dart';

// .............................................................................
/// Builds the widget showing a place
typedef PlaceBuilder = Widget Function(BuildContext context, Tree<Json> place);

// .............................................................................
/// Draws an icon, from a font, an SVG or anything else
/// - [size] The width and height
/// - [color] The color. Null leaves it to the icon.
typedef ShellIconBuilder = Widget Function(
  BuildContext context,
  double size,
  Color? color,
);

// #############################################################################
/// What renting the search field means
class SearchTenant {
  /// Constructor
  /// - [results] Shows what was found over the content. Without it the place
  ///   reads the text itself, e.g. to filter a list.
  const SearchTenant({this.results});

  /// Shows what was found
  final Widget Function(BuildContext context, Tree<Json> place, String query)?
  results;
}

// #############################################################################
/// An independent app. It can run alone or as a part of another app.
///
/// It knows nothing above itself. What it needs from outside it names as an
/// input. What is global, such as the way back out of it, is left to the
/// host.
abstract class AppModule {
  /// Constructor
  const AppModule();

  /// The key of the app within its host
  String get key;

  /// Creates its part of the UI tree
  Tree<Json> buildUiTree();

  /// Its widgets by the ids used in the UI tree
  Map<String, PlaceBuilder> get views => const {};

  /// Its actions by the ids used in the UI tree
  Map<String, ShellAction> get actions => const {};

  /// Its searches by the ids used in the UI tree
  Map<String, SearchTenant> get searches => const {};

  /// Its icons by their ids.
  ///
  /// An id holds in the whole app, and an app with the same id for another
  /// icon is refused. So put the name of the app in front, e.g.
  /// `waterTaps.droplet`. An icon can replace one of the look.
  Map<String, ShellIconBuilder> get icons => const {};

  /// The kinds of controls it brings itself, by the names used in the UI
  /// tree. Like the ids of icons, they hold in the whole app.
  Map<String, ControlKind> get controls => const {};

  /// The apps it contains
  List<Mount> get mounts => const [];

  /// Creates what is needed as input when nobody provides it, i.e. when the
  /// app runs alone. The key is the name of the input.
  Map<String, Tree<Json>> createInputs() => const {};

  /// Is called when the app has become part of a UI tree. Here it adds what
  /// it processes in the supply chain.
  void onMount(MountedApp app) {}
}

// #############################################################################
/// Puts an app into another one
class Mount {
  /// Constructor
  /// - [at] The path of the place in the host it is put into
  /// - [inputs] The paths of the nodes in the host its inputs are connected
  ///   to
  /// - [asDialog] Is the app opened as a dialog?
  const Mount(
    this.module, {
    this.at = '',
    this.inputs = const {},
    this.asDialog = false,
  });

  /// The app
  final AppModule module;

  /// The place in the host
  final String at;

  /// What the inputs are connected to
  final Map<String, String> inputs;

  /// Is the app opened as a dialog?
  final bool asDialog;
}

// #############################################################################
/// An app at its place in the UI tree. The same app may be there twice.
class MountedApp {
  /// Constructor
  MountedApp({required this.module, required this.node, required this.prefix});

  /// The app
  final AppModule module;

  /// The root of its part of the UI tree
  final Tree<Json> node;

  /// What its ids start with, so that they are unique
  final String prefix;

  /// The shell it runs in
  late final Shell shell;

  /// Its scope in the supply chain
  late final Scope scope;

  /// Puts an app into a place of this app while it is running
  late final void Function(Tree<Json> place, Mount mount) runtimeMount;

  // ...........................................................................
  /// Converts an id of the app into the one that is unique in the UI tree
  String id(String local) => prefix.isEmpty ? local : '$prefix:$local';

  // ...........................................................................
  /// Makes all ids in a part of the UI tree unique. Use it for nodes that are
  /// created while the app runs.
  Tree<Json> adopt(Tree<Json> nodes) => nodes..visit((e) => _adopt(e.data));

  // ...........................................................................
  /// Makes the ids unique an action opens a second menu with
  ShellAction adoptAction(ShellAction action) => action.children.isEmpty
      ? action
      : action.withChildren(_actionIds(action.children));

  // ######################
  // Private
  // ######################

  // ...........................................................................
  void _adopt(Json data) {
    _replace(data, UiKey.view, module.views);
    _replace(data, UiKey.action, module.actions);
    _replace(data, UiKey.onStart, module.actions);
    _replace(data, UiKey.onConfirm, module.actions);

    for (final slot in [UiSlot.navLeft, UiSlot.navRight]) {
      if (data[slot] case final Json button) {
        data[slot] = _replace({...button}, UiKey.action, module.actions);
      }
    }

    for (final slot in [UiSlot.toolbar, UiSlot.toolbarGlobal]) {
      if (data[slot] case final List<dynamic> ids) {
        data[slot] = _actionIds(ids);
      }
    }
    for (final slot in [UiSlot.menu, UiSlot.menuGlobal]) {
      if (data[slot] case final List<dynamic> groups) {
        data[slot] = [for (final ids in groups) _actionIds(ids as List)];
      }
    }

    // The dots of a subtitle may run an action
    if (data[UiSlot.subtitle] case final Json subtitle) {
      data[UiSlot.subtitle] = _replace(
        {...subtitle},
        UiKey.action,
        module.actions,
      );
    }

    if (data[UiSlot.search] case final Json search) {
      data[UiSlot.search] = _replace(
        {...search},
        UiKey.tenant,
        module.searches,
      );
    }
  }

  // ...........................................................................
  List<String> _actionIds(List<dynamic> ids) => [
    for (final local in ids.cast<String>())
      module.actions.containsKey(local) ? id(local) : local,
  ];

  // ...........................................................................
  /// Ids the app does not define belong to the shell. They stay as they are.
  Json _replace(Json data, String key, Map<String, Object> own) {
    final local = data[key];
    if (local is String && own.containsKey(local)) {
      data[key] = id(local);
    }
    return data;
  }
}
