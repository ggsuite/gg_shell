// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

import '../app/app_module.dart';
import '../app/shell_control.dart';
import 'shell_steps.dart';

// #############################################################################
/// What the app widget of a platform needs to follow the address
class ShellRouting {
  /// Constructor
  const ShellRouting({
    required this.title,
    required this.delegate,
    required this.parser,
  });

  /// The name of the app, e.g. for the title of the window
  final String title;

  /// Shows the shell and connects its position with the address
  final RouterDelegate<Object> delegate;

  /// Reads the address
  final RouteInformationParser<Object> parser;
}

// #############################################################################
/// How the shell looks.
///
/// The shell decides what is shown and what a touch does. Everything that is
/// drawn comes from here. Extend a ready-made look to replace a part of it.
abstract class ShellLook {
  /// Constructor
  const ShellLook();

  // ...........................................................................
  /// Builds the app widget around everything, e.g. a `WidgetsApp.router`. It
  /// is not used for a shell that is a view of another app.
  Widget buildApp(BuildContext context, ShellRouting routing);

  // ...........................................................................
  /// Puts around a shell what its widgets read from the context, such as
  /// colors. It is used for every shell.
  Widget buildTheme(BuildContext context, Widget child) => child;

  // ...........................................................................
  /// Builds the frame: header, corner buttons, footer, or something else
  /// - [pages] Shows the regions and what lies over them
  Widget buildFrame(BuildContext context, Widget pages);

  // ...........................................................................
  /// Builds a place whose app has no view for it
  Widget buildPlace(BuildContext context, Tree<Json> place);

  // ...........................................................................
  /// Builds the page with all steps of a workflow. An app can use it for
  /// whatever else the user goes through one after the other, e.g. files.
  /// - [steps] Put a [ShellStepTarget] around what is drawn for each of them
  Widget buildSteps(BuildContext context, List<ShellStep> steps) =>
      ShellStepList(steps);

  // ...........................................................................
  /// The color behind the pages
  Color backgroundOf(BuildContext context);

  // ...........................................................................
  /// Draws the controls, by their kinds, see `UiControl`
  Map<String, ControlBuilder> get controls;

  // ...........................................................................
  /// The icons by their ids. The shell needs the ones its own actions name.
  Map<String, ShellIconBuilder> get icons;
}
