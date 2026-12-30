<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Show a flow without a move

## Motivation

- Every dialog and child workflow slid in. For a mode of a page that is wrong:
  the page stays, only the corner buttons change
- An app within another one gets ids of its own. That has to hold for every slot
  that names an action

## Strategy

- Let the place say it, like it says that it comes from the top
- Treat menus like toolbars wherever ids are made unique

## In place

- `ShellOutlet` shows a flow with `inPlace: true` from the first frame on, and
  takes it away with the first one after it was closed
- What lies below is in use again at once, not after the time of a move
- `ShellOutlet.moveLayer` is public. An outlet of your own hands it over as its
  `layerTransition` and moves like the shell

## Menus of apps within apps

- `MountedApp.adopt` makes the ids in the groups of a menu unique
- `MountedApp.adoptAction` does it for the children of an action, so a second
  menu works in an app that is mounted twice

## The search

- The runtime tells the shell what is typed. So the escape key can clear a
  pinned field first, and leave the place with the second press
- `LiveRent` hands over a menu, `searchIsPinned` and `searchCount` like every
  other slot. A view that knows how much it has found rents the count

## Reasons

- `ShellTarget` hands the reason why it cannot be used to a screen reader, as its
  hint. Before, one had to tap it to hear it

## Dependency updates

- `gg_shell_core` brings the slots `menu` and `menuGlobal`, the options of the
  search and `inPlace`

## Open Points

- The shell counts as moving for the usual time after such a flow was opened or
  closed, although nothing is to be seen. Who waits for it from outside waits a
  third of a second
- What a `LiveRent` names has to be unique already, see `MountedApp.id`
