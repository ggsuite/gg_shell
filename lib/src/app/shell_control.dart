// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

// .............................................................................
/// Draws a control
typedef ControlBuilder = Widget Function(
  BuildContext context,
  ShellControl control,
);

// #############################################################################
/// A kind of control an app brings itself, e.g. a color picker
class ControlKind {
  /// Constructor
  /// - [check] Which values the control takes. It also holds for values that
  ///   are set from outside.
  /// - [builder] Draws the control. A look can draw it differently.
  const ControlKind({required this.check, required this.builder});

  /// Which values the control takes
  final ControlCheck check;

  /// Draws the control
  final ControlBuilder builder;
}

// #############################################################################
/// Everything a control needs to be drawn and used.
///
/// It connects an element of the UI tree with the shell. So a control only
/// draws: it decides neither what is allowed nor where a value goes.
class ShellControl {
  /// Constructor
  ShellControl({required this.shell, required this.element})
    : _value = UiValue(element);

  /// The shell the control belongs to
  final Shell shell;

  /// The element that describes the control
  final Tree<Json> element;

  // ...........................................................................
  /// The kind of the control, see [UiControl]
  String get kind => _value.control ?? UiControl.label;

  /// The name of the control
  String get label => shell.textOf(UiNode(element).label);

  // ######################
  // Value
  // ######################

  // ...........................................................................
  /// The effective value, which may be inherited
  Object? get value => _value.value;

  /// The node the value is written to. Null while nothing is chosen.
  Tree<Json>? get owner => _value.owner;

  // ...........................................................................
  /// The name of the node the value is inherited from. Null for own values.
  String? get inheritedFrom {
    final node = _value.inheritedFrom;
    return node == null ? null : shell.textOf(UiNode(node).label);
  }

  // ...........................................................................
  /// Does an own value replace one that could be inherited?
  bool get overrides =>
      _value.isOwn &&
      owner?.parent?.getOrNull<Object>('#${UiKey.values}/${_value.path}') !=
          null;

  // ...........................................................................
  /// Sets the value. Null brings the inherited one back.
  /// - [gesture] Changes made with the same gesture are undone together, see
  ///   [ShellGesture]
  ShellResult set(Object? value, {Object? gesture}) =>
      shell.setValue(element, value, gesture: gesture);

  // ...........................................................................
  /// Brings the inherited value back
  void reset() => set(null);

  // ######################
  // Limits
  // ######################

  // ...........................................................................
  /// The options of a choice
  List<ShellOption> get options => [
    for (final option in _value.options)
      ShellOption(
        value: option[UiKey.value] as Object,
        label: shell.textOf(option[UiKey.label] ?? option[UiKey.value]),
        isChosen: option[UiKey.value] == value,
      ),
  ];

  /// How a choice is shown, the name of a `UiChoiceStyle`
  String? get style => element.data[UiKey.style] as String?;

  /// The smallest number
  num get min => element.data[UiKey.min] as num;

  /// The largest number
  num get max => element.data[UiKey.max] as num;

  /// The distance of two numbers
  num get step => element.data[UiKey.step] as num;

  /// The unit of a number
  String? get unit => element.data[UiKey.unit] as String?;

  /// The largest number of characters of a text
  int get maxLength => element.data[UiKey.maxLength] as int;

  // ######################
  // Action
  // ######################

  // ...........................................................................
  /// What a trigger does, as the shell describes it: `icon`, `label`,
  /// `isEnabled`, `reason` and `isDestructive`. It has the name of the
  /// element, which may differ from the one of the action.
  Json get action => {
    ...ShellReader(shell).describeElement(element),
    'label': label,
  };

  // ######################
  // Private
  // ######################

  final UiValue _value;
}

// #############################################################################
/// An option of a choice
class ShellOption {
  /// Constructor
  const ShellOption({
    required this.value,
    required this.label,
    required this.isChosen,
  });

  /// The value that is set when the option is chosen
  final Object value;

  /// The name of the option in the language of the user
  final String label;

  /// Is it the chosen one?
  final bool isChosen;
}

// #############################################################################
/// What a user does in one go, e.g. dragging a slider or typing a text. All
/// changes made meanwhile are undone together.
class ShellGesture {
  Object _gesture = Object();
  Tree<Json>? _owner;

  // ...........................................................................
  /// Starts a new one
  void start() => _gesture = Object();

  // ...........................................................................
  /// Returns the gesture a change of [control] belongs to. A new one starts
  /// when the value goes to another node: a text field may stay focused while
  /// another node is chosen.
  Object of(ShellControl control) {
    final owner = control.owner;
    if (!identical(owner, _owner)) {
      _owner = owner;
      start();
    }
    return _gesture;
  }
}
