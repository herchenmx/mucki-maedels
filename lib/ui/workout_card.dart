import 'package:material_ui/material_ui.dart';

import '../domain/workout.dart';
import 'section_card.dart';

/// The tick box of the step called [title].
ValueKey<String> tickKey(String title) => ValueKey('tick-$title');

/// "Your workout": prep, warmups, rests and normal sets as a vertical timeline.
/// Only sets can be ticked off; they feed the weight shifted below.
class WorkoutCard extends StatelessWidget {
  const WorkoutCard({
    super.key,
    required this.steps,
    required this.done,
    required this.note,
    required this.target,
    required this.onToggle,
    required this.onReset,
  });

  final List<WorkoutStep> steps;

  /// Ticked step id -> reps entered (0 = none asked).
  final Map<String, int> done;

  /// The working weight block, shown above the timeline.
  final Widget target;

  /// Shown when there are no warmups ("Light enough to go straight into...").
  final String? note;
  final ValueChanged<WorkoutStep> onToggle;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Your workout',
      trailing: !steps.any((s) => s.isSet && done.containsKey(s.id))
          ? null
          : TextButton(onPressed: onReset, child: const Text('Reset ticks')),
      children: [
        const Text(
          "Based on all your inputs, here's your workout for this exercise tailored to you. "
          'Feel free to adjust the settings at any time.',
        ),
        if (note != null) ...[const SizedBox(height: 6), Text(note!, style: helperStyle(context))],
        const SizedBox(height: 14),
        target,
        const SizedBox(height: 16),
        for (var i = 0; i < steps.length; i++)
          _TimelineRow(
            step: steps[i],
            done: steps[i].isSet && done.containsKey(steps[i].id),
            doneReps: done[steps[i].id] ?? 0,
            isFirst: i == 0,
            isLast: i == steps.length - 1,
            onToggle: () => onToggle(steps[i]),
          ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.step,
    required this.done,
    required this.doneReps,
    required this.isFirst,
    required this.isLast,
    required this.onToggle,
  });

  final WorkoutStep step;
  final bool done;
  final int doneReps;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final big = step.isSet;
    final size = big ? 30.0 : 22.0;
    final line = scheme.outlineVariant;
    final warmup = step.kind == StepKind.warmup;
    // Warmups have their own colour so they read apart from the normal sets.
    final accent = warmup ? scheme.tertiary : scheme.primary;
    final onAccent = warmup ? scheme.onTertiary : scheme.onPrimary;
    final iconColor = done ? onAccent : (big ? accent : scheme.onSurfaceVariant);

    // The node only shows where you are; ticking happens in the box at the right.
    final node = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? accent : scheme.surface,
        border: Border.all(color: done || big ? accent : scheme.outline, width: 2),
      ),
      child: step.kind == StepKind.normal
          ? Text(
              '${step.number}',
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, color: iconColor, height: 1),
            )
          : Icon(
              switch (step.kind) {
                StepKind.prep => Icons.tune,
                StepKind.rest => Icons.timer_outlined,
                _ => Icons.fitness_center,
              },
              size: big ? 16 : 13,
              color: iconColor,
            ),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(width: 2, height: 6, color: isFirst ? Colors.transparent : line),
                node,
                Expanded(child: Container(width: 2, color: isLast ? Colors.transparent : line)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: (big ? theme.textTheme.bodyLarge : theme.textTheme.bodyMedium)?.copyWith(
                      fontWeight: big ? FontWeight.w700 : FontWeight.w600,
                      decoration: done ? TextDecoration.lineThrough : null,
                      color: done ? scheme.onSurfaceVariant : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(step.detail, style: big ? null : helperStyle(context)),
                  if (done && doneReps > 0) Text('You did $doneReps reps', style: emphasisStyle(context)),
                ],
              ),
            ),
          ),
          // Prep and rest are only instructions: nothing to tick.
          if (step.isSet)
            Align(
              alignment: Alignment.topCenter,
              child: Semantics(
                label: step.title,
                child: Checkbox(
                  key: tickKey(step.title),
                  value: done,
                  activeColor: accent,
                  checkColor: onAccent,
                  onChanged: (_) => onToggle(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
