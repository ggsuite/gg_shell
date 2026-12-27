// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter_test/flutter_test.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_router/gg_router.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_tree/gg_tree.dart';

import '../garden.dart';
import '../greenhouse.dart';

void main() {
  late Tree<Json> tree;
  late UiNavigation navigation;

  setUp(() {
    tree = const TestGarden().buildUiTree();
    navigation = UiNavigation(
      GgRouteTreeNode.fromTree(tree, scheme: uiRouteScheme),
    );
  });

  tearDown(() => navigation.root.dispose());

  group('UiNavigation', () {
    test('opens nodes and writes their names into the URI', () {
      navigation.open(tree.childByPath('/editor/bed/roses'));
      expect('${navigation.uri}', '/editor?bed=roses');
      expect(navigation.positions, {
        'main': '/editor',
        'bed': '/editor/bed/roses',
      });
      expect(navigation.places.first.node.path, '/editor/bed/roses');
    });

    test('closes an overlay when a place below is opened', () {
      navigation.open(tree.childByPath('/settings/about'));
      expect(navigation.positions['settings'], '/settings/about');
      navigation.open(tree.childByPath('/beds'));
      expect(navigation.positions, {'main': '/beds'});

      navigation
        ..open(tree.childByPath('/settings/about'))
        ..close(tree.childByPath('/settings/about'));
      expect(navigation.positions, {'main': '/beds'});
    });

    test('openUri(uri) goes nowhere when a part does not exist', () {
      expect(navigation.openUri(Uri.parse('/plan/setup/days')), isTrue);
      expect(navigation.openUri(Uri.parse('/plan/nope')), isFalse);
      expect('${navigation.uri}', '/plan/setup/days');
    });

    test('leaves out steps, data and elements', () {
      tree.childByPath('/plan').set('./#values/source', 'can');
      for (final uri in ['/plan/setup/taps', '/tap-list', '/beds/water']) {
        expect(navigation.openUri(Uri.parse(uri)), isFalse, reason: uri);
      }
    });
  });

  group('UiNavigation with sheets', () {
    late UiNavigation navigation;
    late Tree<Json> tree;
    setUp(() {
      tree = const Greenhouse().buildUiTree();
      navigation = UiNavigation(
        GgRouteTreeNode.fromTree(tree, scheme: uiRouteScheme),
      );
    });
    tearDown(() => navigation.root.dispose());

    void open(String path) => navigation.open(tree.childByPath(path));
    bool openUri(String uri) => navigation.openUri(Uri.parse(uri));
    String uri() => '${navigation.uri}';

    test('opens one over a part of the screen, and closes it again', () {
      open('/beds/area/soil');
      open('/beds/area/tools');
      expect(uri(), '/beds?plants=rose&area=soil&tools=box');
      open('/beds/plants/tulip');
      expect(uri(), '/beds?plants=tulip&area=soil&tools=box');
      navigation.close(tree.childByPath('/beds/area/tools/box'));
      expect(uri(), '/beds?plants=tulip&area=soil');

      open('/beds/area/tools/rake');
      open('/beds/area/overview');
      expect(uri(), '/beds?plants=tulip&area=overview');
    });

    test('follows an address, forward and back', () {
      expect(openUri('/beds?area=soil&tools=rake'), isTrue);
      expect(navigation.positions['tools'], '/beds/area/tools/rake');
      expect(openUri('/beds?area=soil'), isTrue);
      expect(navigation.positions, isNot(contains('tools')));
      expect(openUri('/plan/setup/hose?hoses=list/hose'), isTrue);
      expect(navigation.places.first.node.path, '/hoses/list/hose');
      expect(openUri('/plan/setup/hose'), isTrue);
      expect(navigation.positions, {'main': '/plan/setup/hose'});
    });

    test('does not open one again when its place comes back', () {
      for (final leave in [() => open('/plan'), () => openUri('/plan')]) {
        openUri('/beds?tools=box');
        leave();
        open('/beds');
        expect(navigation.positions, isNot(contains('tools')));
      }
    });
  });
}
