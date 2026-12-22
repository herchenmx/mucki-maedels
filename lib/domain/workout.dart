import 'equipment.dart';
import 'plates.dart';
import 'training_mode.dart';
import 'warmup.dart';
import 'weights.dart';

enum StepKind { prep, warmup, normal, rest }

/// One tick-able item on the workout timeline.
class WorkoutStep {
  const WorkoutStep({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    this.loadKg = 0,
    this.reps = 0,
    this.repMax,
    this.number = 0,
    this.restSeconds = 0,
  });

  final String id;
  final StepKind kind;
  final String title;
  final String detail;

  /// Total weight on the equipment for a set, base included and both dumbbells
  /// counted. Zero for prep and rest.
  final double loadKg;

  /// Warmups: the reps to do. Normal sets: the lowest rep of the range.
  final int reps;

  /// Top of the rep range for normal sets (null for everything else).
  final int? repMax;

  /// Weight moved when this set is done with [doneReps] reps (0 = as planned).
  double volumeKg([int doneReps = 0]) => loadKg * (doneReps > 0 ? doneReps : reps);

  /// Every set, warmup or normal, asks how many reps were done when ticked.
  bool get asksReps => isSet;

  /// Position among the normal sets (1-based), 0 for everything else.
  final int number;

  /// How long a rest step lasts; 0 for everything else.
  final int restSeconds;

  bool get isSet => kind == StepKind.warmup || kind == StepKind.normal;
}

/// Stable fingerprint of a workout. Ticks saved for a different plan are ignored.
int workoutSignature(List<WorkoutStep> steps) {
  var h = 0x811c9dc5;
  for (final c in steps.map((s) => '${s.title}|${s.detail}').join('\n').codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7fffffff;
  }
  return h;
}

double _side(double totalKg, double baseKg) => ((totalKg - baseKg) / 2).clamp(0.0, double.infinity);

/// The whole session: prep, warmups, rests and the normal sets, in order.
///
/// Plate-loaded equipment gets plate instructions (per side). The prep always
/// says what to do relative to the set before, and is left out when nothing changes.
List<WorkoutStep> buildWorkout({
  required Equipment equipment,
  required double baseKg,
  required double workingKg,
  required List<WarmupSet> warmups,
  required TrainingMode mode,
  PlateSet? plateSet,
}) {
  final base = equipment.hasBase ? baseKg : 0.0;
  final copies = equipment == Equipment.dumbbell ? 2 : 1;

  final sets = <({StepKind kind, int number, int of, double kg, int reps, String repsText})>[
    for (var i = 0; i < warmups.length; i++)
      (
        kind: StepKind.warmup,
        number: i + 1,
        of: warmups.length,
        kg: warmups[i].weightKg,
        reps: warmups[i].reps,
        repsText: '${warmups[i].reps} reps',
      ),
    for (var i = 0; i < mode.sets; i++)
      (kind: StepKind.normal, number: i + 1, of: mode.sets, kg: workingKg, reps: mode.repMin, repsText: mode.repsLabel),
  ];

  String? prep(double? prevKg, double kg) {
    if (plateSet != null) {
      final to = _side(kg, base);
      if (prevKg != null && plateSet.snapNearest(_side(prevKg, base)) == plateSet.snapNearest(to)) return null;
      final headline = describePlateChange(
        fromPerSideKg: prevKg == null ? 0 : _side(prevKg, base),
        toPerSideKg: to,
        plates: plateSet,
      ).headline;
      if (headline == 'No plates, just the base') return 'Nothing to add: just the empty equipment';
      if (prevKg == null) return headline;
      final keeps = headline.startsWith('Add') || headline.startsWith('Remove');
      return keeps
          ? 'Keep what you have on the bar and ${headline[0].toLowerCase()}${headline.substring(1)}'
          : headline;
    }
    if (prevKg != null && prevKg == kg) return null;
    return equipment == Equipment.dumbbell
        ? 'Pick up dumbbells of ${formatKg(kg)} kg each'
        : 'Set the weight to ${formatKg(kg)} kg';
  }

  String describeSet(double kg, String reps) {
    final total = '${formatKg(kg)} kg';
    if (plateSet != null) {
      final side = _side(kg, base);
      if (side == 0) return '$total (= just the base) × $reps';
      return '$total (= ${formatKg(side)} kg × 2${base > 0 ? ' + ${formatKg(base)} kg base' : ''}) × $reps';
    }
    if (equipment == Equipment.dumbbell) return '$total each × $reps';
    if (base > 0 && kg > base) return '$total (= ${formatKg(kg - base)} kg plates + ${formatKg(base)} kg base) × $reps';
    return '$total × $reps';
  }

  final steps = <WorkoutStep>[];
  void add(StepKind kind, String title, String detail, {double load = 0, int reps = 0, int? repMax, int number = 0, int rest = 0}) => steps.add(
    WorkoutStep(
      id: 's${steps.length}',
      kind: kind,
      title: title,
      detail: detail,
      loadKg: load,
      reps: reps,
      repMax: repMax,
      number: number,
      restSeconds: rest,
    ),
  );

  for (var i = 0; i < sets.length; i++) {
    final set = sets[i];
    final label = set.kind == StepKind.warmup ? 'warmup set #${set.number}' : 'normal set #${set.number}';
    final text = prep(i == 0 ? null : sets[i - 1].kg, set.kg);
    if (i == 0) {
      if (text != null) add(StepKind.prep, 'Prep your equipment for $label', text);
    } else {
      final restSeconds = sets[i - 1].kind == StepKind.warmup
          ? (mode.restSeconds > 60 ? 60 : mode.restSeconds)
          : mode.restSeconds;
      final rest = 'Rest ${formatDuration(restSeconds)}';
      if (text == null) {
        add(StepKind.rest, 'Rest before $label', rest, rest: restSeconds);
      } else {
        add(StepKind.rest, 'Rest & prep your equipment for $label', '$rest. $text', rest: restSeconds);
      }
    }
    add(
      set.kind,
      set.kind == StepKind.warmup ? 'Warmup set #${set.number}' : 'Normal set #${set.number} of ${set.of}',
      describeSet(set.kg, set.repsText),
      load: set.kg * copies,
      reps: set.reps,
      repMax: set.kind == StepKind.normal ? mode.repMax : null,
      number: set.kind == StepKind.normal ? set.number : 0,
    );
  }
  return steps;
}
