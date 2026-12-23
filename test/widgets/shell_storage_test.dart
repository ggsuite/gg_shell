// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter_test/flutter_test.dart';
import 'package:gg_shell/gg_shell.dart';

class _Storage implements ShellStorage {
  _Storage(this.value, {this.isBroken = false});

  String? value;
  final bool isBroken;

  @override
  Future<String?> read(String key) async =>
      isBroken ? throw StateError('cannot read') : value;

  @override
  Future<void> write(String key, String value) async =>
      isBroken ? throw StateError('cannot write') : this.value = value;
}

void main() {
  Future<String?> read(_Storage storage) =>
      ShellPosition(storage, key: 'position').read();

  group('ShellPosition', () {
    test('reads and writes', () async {
      final storage = _Storage(null);
      expect(await read(storage), isNull);
      await ShellPosition(storage, key: 'position').write('{}');
      expect(await read(storage), '{}');
    });

    test('ignores what cannot be read or written', () async {
      expect(await read(_Storage('not json')), isNull);
      expect(await read(_Storage('5')), isNull);
      final broken = _Storage(null, isBroken: true);
      expect(await read(broken), isNull);
      await ShellPosition(broken, key: 'position').write('{}');
    });
  });
}
