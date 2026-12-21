import 'dart:math' as math;

import 'equipment.dart';
import 'muscle_group.dart';
import 'plates.dart';
import 'weights.dart';

class WarmupSet {
  const WarmupSet({required this.weightKg, required this.reps});
  final double weightKg;
  final int reps;

  @override
  bool operator ==(Object other) =>
      other is WarmupSet && other.weightKg == weightKg && other.reps == reps;

  @override
  int get hashCode => Object.hash(weightKg, reps);

  @override
  String toString() => 'WarmupSet(${formatKg(weightKg)} kg x $reps)';
}

/// (fraction of the plate weight, reps) per warmup set, by number of sets.
const warmupProtocols = <int, List<(double, int)>>{
  1: [(0.60, 8)],
  2: [(0.50, 10), (0.70, 5)],
  3: [(0.40, 10), (0.60, 6), (0.80, 3)],
  4: [(0.30, 12), (0.50, 8), (0.70, 4), (0.85, 2)],
};

/// How many warmup sets, decided on the TOTAL working weight (base included):
/// a 117 kg-total leg press is a 4-warmup lift whether or not 50 kg is the sled.
int warmupSetCount(SizeCategory size, double totalKg) {
  switch (size) {
    case SizeCategory.large:
      if (totalKg < 30) return 1;
      if (totalKg < 50) return 2;
      if (totalKg < 80) return 3;
      return 4;
    case SizeCategory.medium:
    case SizeCategory.small:
      if (totalKg < 30) return 0;
      if (totalKg < 50) return 1;
      if (totalKg < 80) return 2;
      return 3;
  }
}

/// Warmup ladder before a working weight of [workingKg] (true total).
///
/// The count comes from the total; the weights ramp on the plate portion
/// (`working - base`) and the base is added back, so a warmup is never lighter
/// than the empty bar / sled. With base 0 this is the plain percentage ladder.
List<WarmupSet> suggestWarmups({
  required MuscleGroup muscle,
  required Equipment equipment,
  required double workingKg,
  required double baseKg,
  PlateSet? plateSet,
}) {
  if (muscle.skipsWarmup) return const [];
  final base = equipment.hasBase ? math.max(0.0, baseKg) : 0.0;
  final plates = workingKg - base;
  // Only the bare bar / sled on the working set: it is its own warmup.
  if (plates <= 0) return const [];

  final count = warmupSetCount(muscle.size, workingKg);
  final protocol = warmupProtocols[count];
  if (protocol == null) return const [];

  final step = equipment.incrementKg;
  final floorKg = math.max(step, base);
  double loadable(double totalKg) {
    // With limited plates, drop to the heaviest weight that can be loaded.
    if (!equipment.usesPlates || plateSet == null) return totalKg;
    return base + plateSet.snapDown((totalKg - base) / 2) * 2;
  }

  final ladder = [
    for (final (pct, reps) in protocol)
      WarmupSet(
        weightKg: loadable(math.max(floorKg, base + floorToStep(plates * pct, step))),
        reps: reps,
      ),
  ];
  // Limited plates can squash neighbouring steps onto the same load (e.g. two
  // sets on the empty bar): repeating a load adds nothing, so keep the first.
  return [
    for (var i = 0; i < ladder.length; i++)
      if (i == 0 || ladder[i].weightKg != ladder[i - 1].weightKg) ladder[i],
  ];
}
