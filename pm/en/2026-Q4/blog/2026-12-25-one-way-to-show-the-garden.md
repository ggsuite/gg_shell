<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# One way to show the garden in all tests

## Motivation

- Eight test files of the widgets started a shell with the same function `show`.
  A change of how a shell is started had to be made eight times

## Strategy

- Keep it once, in `test/garden.dart`, beside the garden it shows
- Hand the runtime back, so that a test says where it comes from

```dart
runtime = await show(tester, at: '/beds');
```

- Leave the two that differ where they are: the test of `ShellApp` hands in what
  is around the screen, the one of `ShellView` shows several shells

## Not a package for tests

- `gg_shell_test` offers such helpers to those who build on this package. This
  package does not use it itself: it would test with something that depends on
  it
- Pub resolves this circle only as long as the major version stays. With 2.0.0
  here, the published helpers would still ask for 1.x, and nothing would resolve

## Open Points

- Nothing changes for those who use the package
