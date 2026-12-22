import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/domain/equipment.dart';
import 'package:mucki_maedels/domain/plates.dart';
import 'package:mucki_maedels/domain/training_mode.dart';
import 'package:mucki_maedels/domain/warmup.dart';
import 'package:mucki_maedels/domain/workout.dart';

void main() {
  test('own numbers replace the mode only where set', () {
    final m = trainingModes[3].tweaked(const ModeTweaks(sets: 5, restSeconds: 90));
    expect((m.sets, m.repMin, m.repMax, m.restSeconds), (5, 12, 15, 90));
    expect(ModeTweaks.none.isEmpty, isTrue);
    expect(ModeTweaks.fromJson(const ModeTweaks(repMin: 8).toJson()).repMin, 8);
  });

  final mode = trainingModes[3]; // normal strength endurance: 3 sets, 12-15 reps, 1 min

  test('every mode says how many normal sets', () {
    expect(trainingModes.map((m) => m.sets), [6, 5, 4, 3, 2]);
  });

  test('plate-loaded: prep, warmup, rest & prep, normal sets', () {
    final steps = buildWorkout(
      equipment: Equipment.barbell,
      baseKg: 20,
      workingKg: 60,
      warmups: const [WarmupSet(weightKg: 40, reps: 10)],
      mode: mode,
      plateSet: PlateSet([5, 10, 15]),
    );
    expect(steps.map((s) => s.kind), [
      StepKind.prep,
      StepKind.warmup,
      StepKind.rest,
      StepKind.normal,
      StepKind.rest,
      StepKind.normal,
      StepKind.rest,
      StepKind.normal,
    ]);
    expect(steps.first.detail, startsWith('Add 10 kg per side (1× 10 kg'));
    expect(steps[2].detail, startsWith('Rest 1 min. Keep what you have on the bar and add 10 kg per side'));
    expect(steps[4].detail, 'Rest 1 min'); // same weight: nothing to prep
    expect(steps.map((s) => s.id).toSet().length, steps.length);
  });

  test('volume counts total weight incl. base, minimum reps for normal sets', () {
    final steps = buildWorkout(
      equipment: Equipment.barbell,
      baseKg: 20,
      workingKg: 40,
      warmups: const [],
      mode: mode,
      plateSet: PlateSet([10]),
    );
    final sets = steps.where((s) => s.isSet).toList();
    expect(sets.map((s) => s.volumeKg()), [480, 480, 480]); // as planned: lowest rep
    expect(sets.first.volumeKg(14), 560); // reps the user entered
    expect(sets.first.repMax, 15);
  });

  test('every set asks for reps, normal sets are numbered', () {
    final steps = buildWorkout(
      equipment: Equipment.barbell,
      baseKg: 20,
      workingKg: 60,
      warmups: const [WarmupSet(weightKg: 40, reps: 10)],
      mode: mode,
      plateSet: PlateSet([10, 20]),
    );
    expect(steps.where((s) => s.asksReps).map((s) => s.kind).toSet(), {StepKind.warmup, StepKind.normal});
    expect(steps.where((s) => s.kind == StepKind.normal).map((s) => s.number), [1, 2, 3]);
  });

  test('dumbbells count both and machines have no plate maths', () {
    final db = buildWorkout(
      equipment: Equipment.dumbbell,
      baseKg: 0,
      workingKg: 10,
      warmups: const [],
      mode: mode,
    );
    expect(db.first.detail, 'Pick up dumbbells of 10 kg each');
    expect(db.firstWhere((s) => s.isSet).volumeKg(), 10 * 12 * 2);
  });

  test('signature changes with the plan', () {
    List<WorkoutStep> plan(double kg) => buildWorkout(
          equipment: Equipment.machine,
          baseKg: 0,
          workingKg: kg,
          warmups: const [],
          mode: mode,
        );
    expect(workoutSignature(plan(40)), workoutSignature(plan(40)));
    expect(workoutSignature(plan(40)), isNot(workoutSignature(plan(45))));
  });
}
