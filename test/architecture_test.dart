// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps the folders of `lib/src` apart: what each one may import.
void main() {
  const allowed = {
    'navigation': <String>{},
    'app': {'navigation'},
    'widgets': {'app'},
  };

  final folders = Directory('lib/src').listSync().whereType<Directory>();
  for (final folder in folders) {
    final name = folder.uri.pathSegments.lastWhere((e) => e.isNotEmpty);
    test('$name imports only what it may know', () {
      expect(allowed, contains(name));
      final imported = <String>{
        for (final file in folder.listSync().cast<File>())
          for (final match in RegExp(
            r"^import '\.\./(\w+)/",
            multiLine: true,
          ).allMatches(file.readAsStringSync()))
            match.group(1)!,
      };
      expect(imported.difference(allowed[name]!), isEmpty);
    });
  }

  test('no file knows a library of widgets', () {
    final files = Directory('lib').listSync(recursive: true).whereType<File>();
    for (final file in files) {
      final text = file.readAsStringSync();
      for (final library in ['shadcn_ui', 'material_ui', 'flutter/material']) {
        expect(text, isNot(contains('package:$library')), reason: file.path);
      }
    }
  });
}
