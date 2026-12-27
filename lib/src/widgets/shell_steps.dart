// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:flutter/widgets.dart';
import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

import 'shell_scope.dart';
import 'shell_target.dart';

// #############################################################################
/// One of several things the user goes through, e.g. a step of a workflow
class ShellStep {
  /// Constructor
  /// - [label] What it is called
  /// - [summary] Says more about it
  /// - [status] Is the user there, and is it finished?
  /// - [lockedBy] Why it cannot be opened yet. Null if it can.
  /// - [onOpen] Goes there
  const ShellStep({
    required this.label,
    this.summary,
    required this.status,
    this.lockedBy,
    required this.onOpen,
  });

  /// What it is called
  final String label;

  /// Says more about it
  final String? summary;

  /// Is the user there, and is it finished?
  final StepStatus status;

  /// Why it cannot be opened yet
  final String? lockedBy;

  /// Goes there
  final VoidCallback onOpen;

  // ...........................................................................
  /// Is it one that cannot be opened yet?
  bool get isLocked => lockedBy != null;

  // ...........................................................................
  /// What the shell says about the step, for a screen reader
  ShellText get spoken => isLocked
      ? ShellText.stepLocked
      : switch (status) {
          StepStatus.current => ShellText.stepCurrent,
          StepStatus.done => ShellText.stepDone,
          StepStatus.problem => ShellText.stepProblem,
          StepStatus.pending => ShellText.stepPending,
        };
}

// #############################################################################
/// Opens a [step] when it is tapped. One that is locked says what is missing.
///
/// A look puts it around what it draws for a step. A screen reader reads the
/// step from it, so what is drawn is not read out.
class ShellStepTarget extends StatelessWidget {
  /// Constructor
  const ShellStepTarget({super.key, required this.step, required this.child});

  /// The step
  final ShellStep step;

  /// What is shown
  final Widget child;

  // ...........................................................................
  @override
  Widget build(BuildContext context) => ShellTarget(
    label: step.label,
    value: [?step.summary, context.shellText(step.spoken)].join(', '),
    isEnabled: !step.isLocked,
    isSelected: step.status == StepStatus.current,
    reason: step.lockedBy,
    onTap: step.onOpen,
    child: ExcludeSemantics(child: child),
  );
}

// #############################################################################
/// Steps below each other, drawn with plain texts. It is what a look shows that
/// brings nothing of its own, see `ShellLook.buildSteps`.
class ShellStepList extends StatelessWidget {
  /// Constructor
  const ShellStepList(this.steps, {super.key});

  /// The steps
  final List<ShellStep> steps;

  // ...........................................................................
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final step in steps)
          ShellStepTarget(
            step: step,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('${_signOf(step)} ${step.label}'),
            ),
          ),
      ],
    ),
  );

  // ...........................................................................
  static String _signOf(ShellStep step) => step.isLocked
      ? '–'
      : switch (step.status) {
          StepStatus.current => '›',
          StepStatus.done => '✓',
          StepStatus.problem => '!',
          StepStatus.pending => '·',
        };
}

// #############################################################################
/// Shows all steps of the workflow a [StepsPage] belongs to, as the look draws
/// them
class ShellStepsPage extends StatefulWidget {
  /// Constructor
  /// - [place] The page of the workflow, see [StepsPage]
  const ShellStepsPage(this.place, {super.key});

  /// The page of the workflow
  final Tree<Json> place;

  @override
  State<ShellStepsPage> createState() => _ShellStepsPageState();
}

class _ShellStepsPageState extends State<ShellStepsPage> {
  /// The workflow as it was last. It stays while the page moves out, also when
  /// the workflow is left at the same time.
  Json _workflow = const {};

  // ...........................................................................
  @override
  Widget build(BuildContext context) => ShellNodeBuilder<Object?>(
    path: 'workflow',
    builder: (context, workflow) {
      final path = StepsPage.workflowOf(widget.place)?.path;
      if (workflow is Json && workflow['path'] == path) {
        _workflow = workflow;
      }
      final steps = (_workflow['steps'] as List?) ?? const <Json>[];
      return context.look.buildSteps(context, [
        for (final step in steps.cast<Json>()) _stepOf(context, step),
      ]);
    },
  );

  // ...........................................................................
  ShellStep _stepOf(BuildContext context, Json step) {
    final shell = context.runtime.shell;
    return ShellStep(
      label: step['label'] as String,
      status: StepStatus.values.byName(step['status'] as String),
      lockedBy: step['lockedBy'] as String?,
      onOpen: () {
        final place = shell.tree.childByPathOrNull(step['path'] as String);
        if (place != null) {
          shell.openStep(place);
        }
      },
    );
  }
}
