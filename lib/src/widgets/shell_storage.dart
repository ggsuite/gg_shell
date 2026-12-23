// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:convert';

// #############################################################################
/// Keeps the position across restarts
abstract interface class ShellStorage {
  /// Returns what was saved, or null
  Future<String?> read(String key);

  /// Saves a value
  Future<void> write(String key, String value);
}

// #############################################################################
/// Saves the position of a shell. A position that cannot be read or saved must
/// not keep the app from running.
class ShellPosition {
  /// Constructor
  /// - [key] What the position is saved under
  const ShellPosition(this.storage, {required this.key});

  /// Where the position is saved
  final ShellStorage storage;

  /// What the position is saved under
  final String key;

  // ...........................................................................
  /// Returns the saved position, or null if there is none that can be read
  Future<String?> read() async {
    try {
      final saved = await storage.read(key);
      return saved != null && jsonDecode(saved) is Map ? saved : null;
    } catch (_) {
      return null;
    }
  }

  // ...........................................................................
  /// Saves the position
  Future<void> write(String position) async {
    try {
      await storage.write(key, position);
    } catch (_) {
      // The position is lost with the next start, nothing else
    }
  }
}
