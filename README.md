<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# gg_shell

[![pub package](https://img.shields.io/pub/v/gg_shell.svg)](https://pub.dev/packages/gg_shell)

An app shell for Flutter without a look: independent apps plug into one shell
with parallel regions, workflows, undo and help. A look draws it.

## Motivation

Several apps shall live in one: each with its pages, dialogs and workflows,
none knowing the others, and all sharing one header, one help line and one way
back. This package runs them. An app is a module that describes its places and
controls in a tree. The shell does the rest: navigation with deep links,
regions side by side, undo, help on touch, and control from outside.

How it looks is none of its business. A look draws the frame and the controls,
so the same apps can appear in another design.

## Installation

```bash
flutter pub add gg_shell
```

## Usage

An app is a module, and `ShellApp` runs it with a look. `PlainLook` is a small
one in [the example](example/gg_shell_example.dart). The example also shows a
page from below, the page with all steps of a workflow, and a dialog over a
workflow:

```dart
import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_shell/gg_shell.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

void main() => runApp(
  ShellApp(
    runtime: ShellRuntime(const GardenModule()),
    look: const PlainLook(),
    title: 'Garden',
  ),
);

/// An app: it describes its places and controls, and draws nothing
class GardenModule extends AppModule {
  /// Constructor
  const GardenModule();

  @override
  String get key => 'garden';

  @override
  Tree<Json> buildUiTree() => Ui.app(
    key,
    label: 'Garden',
    children: [
      Ui.page(
        'beds',
        label: 'Beds',
        undo: true,
        values: {'water': 30},
        rents: rent(toolbar: ['undo', 'redo']),
        children: [
          Ui.number(
            'water',
            label: 'Water',
            value: '#water',
            min: 0,
            max: 100,
            step: 10,
          ),
          Ui.toggle('mulch', label: 'Mulch', value: '#mulch'),
        ],
      ),
    ],
  );
}
```

## Limitations

- It ships no look. Write one by extending `ShellLook`, or take a ready-made
  one
- `Navigator` is not there, so `showDialog` does not work. Describe a dialog
  as a place instead
- The back button of Android is connected in a `ShellApp` only. Around a
  `ShellView` the app decides, e.g. with `Shell.back`
- An app that was mounted while the host runs is not taken out again

## Documentation

- [API reference](https://pub.dev/documentation/gg_shell/latest/)
- [Changelog](CHANGELOG.md)

## How it works

| You want to …                              | Use                              |
| ------------------------------------------ | -------------------------------- |
| run a shell as the whole app               | `ShellApp`                       |
| put a shell, or several, into another app  | `ShellView`, a runtime for each  |
| put an app into another one                | `Mount` in its `AppModule`       |
| run an app on its own                      | `HostModule`                     |
| draw the frame or the controls differently | `ShellLook`                      |
| add an icon or a kind of control           | `icons`, `controls` of a module  |
| let what is behind a dialog be touched     | `showsBehind: true` of its place |
| show a dialog without a move               | `inPlace: true` of its place     |
| move dialogs in an outlet of your own      | `ShellOutlet.moveLayer`          |
| let a page come from below                 | `Ui.sheet` of `gg_shell_core`    |
| show sheets over an outlet of your own     | `ShellSheets`                    |
| draw the steps of a workflow               | `buildSteps` of the look         |
| list something else like steps, e.g. files | `context.look.buildSteps`        |
| say why a tap is not possible              | `ShellTarget`                    |
| add a language to the texts of the shell   | `texts` of `ShellRuntime`        |
| find out what a look does not draw yet     | `missingInLook` in a test        |

A `ShellView` owns neither the address of the platform nor its back button nor
the window. It reports its position with `onUriChange`, and the app around it
decides what happens with it.

Every workflow with several steps gets a page that lists them, at
`?<workflow>-steps=all`. The action `workflow.steps` opens it. The slot
`subtitle` names that action, so a look can make a button of the subtitle.

## Status

New. The API is used by few apps so far. Breaking changes come with a new
major version.

## License

MIT — see [LICENSE](LICENSE).
