import 'package:material_ui/material_ui.dart';

import '../domain/workout.dart';
import 'section_card.dart';

/// "Your workout": prep, warmups, rests and normal sets as a vertical timeline.
/// Every step can be ticked off; ticked sets feed the weight shifted below.
class WorkoutCard extends StatelessWidget {
  const WorkoutCard({
    super.key,
    required this.steps,
    required this.done,
    required this.note,
    required this.onToggle,
    required this.onReset,
  });

  final List<WorkoutStep> steps;

  /// Ticked step id -> reps entered (0 = none asked).
  final Map<String, int> done;

  /// Shown when there are no warmups ("Light enough to go straight into...").
  final String? note;
  final ValueChanged<WorkoutStep> onToggle;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Your workout',
      trailing: done.isEmpty ? null : TextButton(onPressed: onReset, child: const Text('Reset ticks')),
      children: [
        const Text(
          "Based on all your inputs, here's your workout for this exercise tailored to you. "
          'Feel free to adjust the settings at any time.',
        ),
        if (note != null) ...[const SizedBox(height: 6), Text(note!, style: helperStyle(context))],
        const SizedBox(height: 14),
        for (var i = 0; i < steps.length; i++)
          _TimelineRow(
            step: steps[i],
            done: done.containsKey(steps[i].id),
            doneReps: done[steps[i].id] ?? 0,
            isFirst: i == 0,
            isLast: i == steps.length - 1,
            onTap: () => onToggle(steps[i]),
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
    required this.onTap,
  });

  final WorkoutStep step;
  final bool done;
  final int doneReps;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final big = step.isSet;
    final size = big ? 30.0 : 22.0;
    final line = scheme.outlineVariant;
    final icon = switch (step.kind) {
      StepKind.prep => Icons.tune,
      StepKind.rest => Icons.timer_outlined,
      _ => Icons.fitness_center,
    };

    final node = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? scheme.primary : scheme.surface,
        border: Border.all(color: done || big ? scheme.primary : scheme.outline, width: 2),
      ),
      child: Icon(
        done ? Icons.check : icon,
        size: big ? 16 : 13,
        color: done ? scheme.onPrimary : (big ? scheme.primary : scheme.onSurfaceVariant),
      ),
    );

    return Semantics(
      checked: done,
      button: true,
      label: step.title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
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
            ],
          ),
        ),
      ),
    );
  }
}
