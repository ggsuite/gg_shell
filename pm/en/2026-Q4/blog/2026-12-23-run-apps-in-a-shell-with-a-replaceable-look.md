<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Run apps in a shell with a replaceable look

## Motivation

- Independent apps shall live in one app and share a header, a help line and
  a way back, without knowing each other
- Behavior and look of such a shell are easily mixed. Then a second design
  means a second shell

## Strategy

- Take the description of an app from a tree and everything that decides from
  `gg_shell_core`. Add what needs Flutter: pages, touch, focus, address
- Ask a look for everything that is drawn
- Try the split with a second look. `PlainLook` in the example draws a whole
  shell with about 130 lines

## Apps are modules

- `AppModule` has a tree, views, actions, searches and icons. `Mount` puts it
  into another one and connects its inputs
- Ids become unique on mounting, so a module can be mounted twice
- `HostModule` runs a module on its own

## A look draws

- `ShellLook` has methods for the app widget, the frame and a page without a
  view, and one builder for each kind of control
- A control gets a `ShellControl`: label, value, limits, and a way to set it.
  Help, undo and following the tree are put around it
- Modules bring icons and kinds of controls of their own. An icon is a
  builder, so a font and an SVG are the same
- What a look does not know is shown by its name, and `missingInLook` finds it
  in a test

## The whole app or a view

- `ShellApp` owns the address of the platform and the window
- `ShellView` owns neither. It reports its position, and the app around it
  decides. Several of them run side by side, also in one supply chain

```mermaid
flowchart TB
  M[AppModule] --> R[ShellRuntime]
  R --> A[ShellApp]
  R --> V[ShellView]
  L[ShellLook] --> A
  L --> V
```

## What lies behind

- A place can say `showsBehind`. What is behind it shows through and can be
  touched, by hand, by keyboard and by a screen reader
- It is off by default and not inherited

## Saved positions

- The position is saved and restored. A saved one that cannot be read does not
  keep the shell from starting

## Open Points

- The back button of Android is not connected
- `Navigator` is missing, so `showDialog` does not work
- An app that was mounted while the host runs is never taken out
