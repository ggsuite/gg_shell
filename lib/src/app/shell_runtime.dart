// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:async';

import 'package:gg_json/gg_json.dart';
import 'package:gg_router/gg_router.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:gg_tree_supply_chain/gg_tree_supply_chain.dart';
import 'package:gg_value/gg_value.dart';
import 'package:supply_chain/supply_chain.dart';

import '../navigation/ui_navigation.dart';
import 'app_module.dart';
import 'shell_activity.dart';
import 'shell_control.dart';

// #############################################################################
/// Puts an app with all apps in it together and connects UI tree, router,
/// shell and supply chain.
class ShellRuntime {
  // ...........................................................................
  /// Constructor
  /// - [module] The app to be run
  /// - [languages] The languages of the user, the preferred one first
  /// - [texts] What the shell says itself. Here the host adds languages.
  /// - [parentScope] The scope the shell gets a scope of its own in. By
  ///   default a supply chain of its own is created.
  /// - [scopeKey] The key of that scope. Shells with the same parent need
  ///   different ones.
  ShellRuntime(
    AppModule module, {
    List<String> languages = const [fallbackLanguage],
    ShellTexts texts = const ShellTexts(),
    Scope? parentScope,
    String scopeKey = 'app',
  }) : _actions = coreActionsOf(texts) {
    tree = _mount(module, prefix: '');
    module.createInputs().forEach(_connectOwnInput);
    _addStepsPages(tree, texts);

    route = GgRouteTreeNode.fromTree(tree, scheme: uiRouteScheme);
    shell = Shell(
      tree: tree,
      navigation: UiNavigation(route),
      actions: _actions,
      languages: languages,
      texts: texts,
      checks: _checks,
    );

    scope = parentScope == null
        ? Scope.root(key: scopeKey, scm: Scm())
        : ScopeBluePrint(key: scopeKey).instantiate(scope: parentScope);
    _ownsScope = parentScope != null;
    treeSupply = TreeSupplyChain(tree: tree, parent: scope);
    supply = ShellSupply(shell: shell, parent: scope);
    activity = ShellActivity(supply);

    _initSearch();
    _initApps();
    tree
      ..addListener(_onTreeChange)
      ..addListener(activity.onTreeChange);
    shell
      ..reportOf = _reportOf
      ..onLanguagesChange = ((value) => supply.languages.product = value)
      ..onStateChange = _onStateChange;
  }

  /// The UI tree with the parts of all apps
  late final Tree<Json> tree;

  /// The root node of the router
  late final GgRouteTreeNode route;

  /// The shell
  late final Shell shell;

  /// The scope the shell and the apps have their nodes in
  late final Scope scope;

  /// The bridge between UI tree and supply chain
  late final TreeSupplyChain treeSupply;

  /// The interface of the shell to the outside
  late final ShellSupply supply;

  /// Knows whether everything has come to rest
  late final ShellActivity activity;

  /// The text the user searches for. It is a part of the URI.
  late final GgValue<String> query;

  /// All widgets by the ids used in the UI tree
  final Map<String, PlaceBuilder> views = {};

  /// All searches by the ids used in the UI tree
  final Map<String, SearchTenant> searches = {};

  /// The icons the apps bring, by their ids
  final Map<String, ShellIconBuilder> icons = {};

  /// The kinds of controls the apps bring, by their names
  final Map<String, ControlKind> controls = {};

  /// All apps, the outermost one first
  final List<MountedApp> apps = [];

  // ...........................................................................
  /// Stops everything
  void dispose() {
    _isDisposed = true;

    // What was scheduled before must not reach nodes that are gone
    shell
      ..onStateChange = (() {})
      ..onLanguagesChange = (_) {}
      ..onQuery = (_) {};
    tree
      ..removeListener(_onTreeChange)
      ..removeListener(activity.onTreeChange);
    route.dispose();

    // Those who use nodes go before those who offer them
    _appsScope.dispose();
    supply.dispose();
    treeSupply.dispose();
    if (_ownsScope) {
      scope.dispose();
    }
  }

  // ...........................................................................
  /// App data decide what is a route: a step may be skipped. So the router
  /// looks again, and leads on when the step the user is at is gone.
  void _onStateChange() {
    route.refresh();
    supply.refresh();
  }

  // ...........................................................................
  /// Returns the app a node of the UI tree belongs to
  MountedApp appOf(Tree<Json> node) {
    for (final place in UiNode(node).upwards) {
      for (final app in apps) {
        if (identical(app.node, place)) {
          return app;
        }
      }
    }
    return apps.first;
  }

  // ######################
  // Private
  // ######################

  final Map<String, ShellAction> _actions;

  /// Which values the kinds of controls take. The shell reads the same map, so
  /// it also knows the kinds of an app that is mounted later.
  final Map<String, ControlCheck> _checks = {...uiControlChecks};

  /// Is the scope one that was created in the scope of somebody else?
  late final bool _ownsScope;

  /// Which app has brought an icon or a kind of control
  final Map<String, Type> _bringers = {};

  // ######################
  // Mounting
  // ######################

  // ...........................................................................
  Tree<Json> _mount(AppModule module, {required String prefix}) {
    final node = module.buildUiTree();
    final app = MountedApp(module: module, node: node, prefix: prefix);
    app.adopt(node);
    apps.add(app);

    module.views.forEach((id, view) => views[app.id(id)] = view);
    module.actions.forEach(
      (id, action) => _actions[app.id(id)] = app.adoptAction(action),
    );
    module.searches.forEach((id, search) => searches[app.id(id)] = search);

    _collect('icon', module.icons, into: icons, by: module);
    _collect('control', module.controls, into: controls, by: module);
    module.controls.forEach((id, kind) => _checks[id] = kind.check);

    for (final mount in module.mounts) {
      final path = [
        if (prefix.isNotEmpty) prefix,
        if (mount.at.isNotEmpty) mount.at,
        mount.module.key,
      ].join('/');
      final child = _mount(mount.module, prefix: path);

      _connect(child, mount, hostPrefix: prefix);
      node.childByPath(mount.at).addChildren([child]);
    }
    return node;
  }

  // ...........................................................................
  /// Takes over what an app brings under ids that hold in the whole app. The
  /// same app may be there twice, two apps must not use the same id.
  void _collect<T>(
    String what,
    Map<String, T> brought, {
    required Map<String, T> into,
    required AppModule by,
  }) {
    for (final MapEntry(key: id, :value) in brought.entries) {
      final type = by.runtimeType;
      final first = _bringers.putIfAbsent('$what $id', () => type);
      final isReadyMade = what == 'control' && uiControlChecks.containsKey(id);
      if (first != type || isReadyMade) {
        throw StateError(
          'The $what "$id" of $type is there already'
          '${isReadyMade ? '' : ', $first brings it'}.',
        );
      }
      into[id] = value;
    }
  }

  // ...........................................................................
  /// Puts an app into a place while the app is running
  /// - [host] The app the place belongs to
  void mount(Tree<Json> place, Mount mount, {required MountedApp host}) {
    final count = apps.length;
    final child = _mount(
      mount.module,
      prefix: '${place.path.substring(1)}/${mount.module.key}',
    );
    _connect(child, mount, hostPrefix: host.prefix);
    place.addChildren([child]);
    _addStepsPages(child, shell.texts);
    apps.skip(count).toList().forEach(_start);
  }

  // ...........................................................................
  /// Gives the workflows of an app the page with all their steps
  static void _addStepsPages(Tree<Json> app, ShellTexts texts) =>
      StepsPage.addTo(
        app,
        label: texts[ShellText.allSteps],
        help: texts[ShellText.allStepsHelp],
      );

  // ...........................................................................
  void _connect(Tree<Json> child, Mount mount, {required String hostPrefix}) {
    if (mount.asDialog) {
      child.data[UiKey.kind] = UiKind.dialog.name;
    }
    child.data[UiKey.inputs] = {
      for (final MapEntry(:key, :value) in mount.inputs.entries)
        // An input starting with ">" is one of the host itself
        key: hostPrefix.isEmpty || value.startsWith('>')
            ? value
            : '$hostPrefix/$value',
    };
  }

  // ...........................................................................
  /// Connects an input of the outermost app, which has no host to do it
  void _connectOwnInput(String name, Tree<Json> source) {
    tree.addChildren([source]);
    final inputs = (tree.data[UiKey.inputs] as Json?) ?? {};
    tree.data[UiKey.inputs] = {...inputs, name: source.key};
  }

  // ...........................................................................
  void _initApps() {
    _appsScope = const ScopeBluePrint(key: 'apps').instantiate(scope: scope);
    apps.toList().forEach(_start);
  }

  late final Scope _appsScope;
  int _scopeCount = 0;

  // ...........................................................................
  /// Gives an app its scope and lets it add what it processes
  void _start(MountedApp app) {
    app
      ..shell = shell
      ..runtimeMount = ((place, mount) => this.mount(place, mount, host: app))
      ..scope = ScopeBluePrint(key: '${app.module.key}${_scopeCount++}')
          .instantiate(scope: _appsScope)
      ..module.onMount(app);
    _listenToReports(app);
  }

  // ######################
  // Status of steps
  // ######################

  // ...........................................................................
  /// Has the shell read again when an app reports another status of a step
  void _listenToReports(MountedApp app) {
    final keys = <String>{
      for (final step in app.node.lsNodes())
        if (identical(appOf(step), app)) ?step.data[UiKey.status] as String?,
    };

    for (final key in keys) {
      NodeBluePrint<int>(
        key: '${key}Listener',
        initialProduct: 0,
        suppliers: [key],
        produce: (_, previous, _) {
          scheduleMicrotask(supply.refresh);
          return previous + 1;
        },
      ).addTo(app.scope);
    }
  }

  // ...........................................................................
  StepReport? _reportOf(Tree<Json> step) {
    final key = step.data[UiKey.status] as String?;
    if (key == null) {
      return null;
    }
    final reports = appOf(step).scope.node<Map<String, StepReport>>(key);
    return reports?.product[step.path];
  }

  // ######################
  // Search and position
  // ######################

  bool _isScheduled = false;
  bool _isDisposed = false;

  // ...........................................................................
  void _initSearch() {
    query = route.findOrCreateParam<String>(name: 'q', seed: '');
    shell
      ..onQuery = ((text) => query.value = text)
      ..currentQuery = () => query.value;
  }

  // ...........................................................................
  void _onTreeChange(TreeChange<Json> change) {
    final concernsPosition =
        change is! TreeDataChange<Json> || change.touches(UiKey.route);
    if (concernsPosition && !_isScheduled) {
      _isScheduled = true;
      scheduleMicrotask(_onPositionChange);
    }
  }

  // ...........................................................................
  void _onPositionChange() {
    _isScheduled = false;
    if (_isDisposed) {
      return;
    }
    shell.onPositionChange();

    // A place without a search ends the one that was running. A deep link
    // with a text to be searched for opens the field.
    final rent = shell.rents[UiSlot.search];
    final canSearch = rent != null && !rent.isEmpty;
    if (!canSearch && shell.isSearching) {
      shell.isSearching = false;
    } else if (canSearch && query.value.isNotEmpty && !shell.isSearching) {
      shell.isSearching = true;
    }
  }
}
