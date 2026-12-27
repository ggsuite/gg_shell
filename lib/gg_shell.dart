// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

/// An app shell for Flutter without a look: independent apps plug into one
/// shell with parallel regions, workflows, undo and help. A look draws it.
library;

export 'src/app/app_module.dart';
export 'src/app/host_module.dart';
export 'src/app/shell_activity.dart';
export 'src/app/shell_control.dart';
export 'src/app/shell_runtime.dart';
export 'src/navigation/ui_navigation.dart';
export 'src/widgets/element_control.dart';
export 'src/widgets/help_target.dart';
export 'src/widgets/live_rent.dart';
export 'src/widgets/place_page.dart';
export 'src/widgets/shell_action_target.dart';
export 'src/widgets/shell_app.dart';
export 'src/widgets/shell_body.dart';
export 'src/widgets/shell_hints.dart';
export 'src/widgets/shell_icon.dart';
export 'src/widgets/shell_look.dart';
export 'src/widgets/shell_look_check.dart';
export 'src/widgets/shell_outlet.dart' hide ShellCovered;
export 'src/widgets/shell_pages.dart';
export 'src/widgets/shell_scope.dart';
export 'src/widgets/shell_steps.dart' hide ShellStepsPage;
export 'src/widgets/shell_storage.dart';
export 'src/widgets/shell_target.dart';
export 'src/widgets/shell_view.dart';
