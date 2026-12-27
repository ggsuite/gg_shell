<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Let pages come from below

## Motivation

- A region could be covered by an overlay only, which takes the whole screen. A
  list at the left and tools at the right could not be used together
- The page with all steps of a workflow needs a place to be drawn, and every
  look should have one without writing it
- The back button of Android closed the app, wherever the user was

## Strategy

- Draw a sheet where the pages of its region are drawn. Then it is as large as
  they are, and what is beside it stands still
- Give a look what is hard to get right, and leave the drawing to it: what a tap
  does, what a screen reader says, why something is locked

## Sheets

- `ShellOutlet` and `RegionOutlet` show the sheets of their region without
  anything to be done. `ShellSheets` does it for an outlet of your own
- A sheet takes 340 ms, like every other move. The page below stays built, so it
  is there again as it was, scrolled to the same place
- What a sheet covers takes no touch and no focus, and is not read out. What
  shows through does
- A sheet opened together with its place comes from below as well, and one whose
  place is left moves out before it is gone

## Steps

- `ShellRuntime` adds the page to every workflow with several steps
- `ShellLook.buildSteps` draws them. By default they are plain lines
- An app can hand in steps of its own, e.g. files:

```dart
context.look.buildSteps(context, [
  for (final file in files)
    ShellStep(
      label: file.name,
      status: file.isDone ? StepStatus.done : StepStatus.pending,
      onOpen: () => open(file),
    ),
]);
```

- `ShellTarget` came out of `ShellActionTarget`: a widget that does something or
  says why it cannot

## Back

- `ShellApp` hands the back button and the back gesture over to the shell, and
  tells the system whether there is something to go back from. With the gesture
  of newer versions of Android the system would close the app without asking
- What is within the screen is asked first, e.g. a navigator with a dialog

## Dependency updates

- `gg_shell_core` brings sheets, flows over any page and `Shell.back`

## Open Points

- A `ShellView` has no back button, for it does not own the screen. The app
  around it can call `Shell.back`
