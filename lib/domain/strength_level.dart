import 'dart:math' as math;

import 'equipment.dart';
import 'muscle_group.dart';

enum StrengthLevel {
  beginner('Beginner', 'Just started, or still learning the movement.'),
  novice('Novice', 'Training regularly for a few months; weights still go up often.'),
  intermediate('Intermediate', 'Training consistently for a year or more; progress comes more slowly.'),
  advanced('Advanced', 'Several years of dedicated training; progress takes months.'),
  elite('Elite', 'Competition-level strength.');

  const StrengthLevel(this.label, this.description);
  final String label;
  final String description;
}

/// Bodyweight ratio of the Beginner level, and the step to each next level,
/// by muscle size. Approximate, based on strength standards for women.
const _ratioStart = {
  SizeCategory.large: 0.5,
  SizeCategory.medium: 0.3,
  SizeCategory.small: 0.2,
};
const _ratioStep = {
  SizeCategory.large: 0.4,
  SizeCategory.medium: 0.25,
  SizeCategory.small: 0.15,
};

/// 1RM (total weight, base included) needed for each level, Beginner first.
///
/// For equipment with a base (bar, Smith carriage, sled) no level can sit below
/// the base itself, and each level stays at least one plate step above the
/// previous one, so a light lifter on a barbell still sees distinct levels.
/// Dumbbells: the ratio uses both dumbbells, so these are totals for the pair.
List<double> levelThresholdsKg({
  required SizeCategory size,
  required double bodyweightKg,
  required Equipment equipment,
  required double baseKg,
}) {
  final raw = [
    for (var i = 0; i < StrengthLevel.values.length; i++)
      bodyweightKg * (_ratioStart[size]! + i * _ratioStep[size]!),
  ];
  final base = equipment.hasBase ? baseKg : 0.0;
  if (base <= 0) return raw;

  final step = equipment.incrementKg;
  final out = <double>[];
  for (var i = 0; i < raw.length; i++) {
    final floor = i == 0 ? base : out[i - 1] + step;
    out.add(math.max(raw[i], floor));
  }
  return out;
}

/// The 1RM (total weight, base included) that sits at [level]: what the user is
/// assumed to lift when they only know their level, not their max. Same scale as
/// [levelThresholdsKg], so for dumbbells this is the total for the pair.
/// [baseKg] null = base not known yet, so no floor is applied.
double oneRmForLevelKg({
  required StrengthLevel level,
  required SizeCategory size,
  required double bodyweightKg,
  required Equipment equipment,
  double? baseKg,
}) {
  final kg = levelThresholdsKg(
    size: size,
    bodyweightKg: bodyweightKg,
    equipment: equipment,
    baseKg: baseKg ?? 0,
  )[level.index];
  return (kg * 2).round() / 2; // nearest 0.5 kg
}

class StrengthResult {
  const StrengthResult({
    required this.level,
    required this.next,
    required this.progress,
    required this.nextThresholdKg,
    required this.beginnerThresholdKg,
  });

  /// Null = below Beginner.
  final StrengthLevel? level;

  /// Null at Elite.
  final StrengthLevel? next;

  /// 0..1 of the way from [level] to [next]. 1 at Elite.
  final double progress;
  final double? nextThresholdKg;
  final double beginnerThresholdKg;
}

/// Places [oneRmKg] (total weight) among the five levels.
StrengthResult classifyStrength({required double oneRmKg, required List<double> thresholdsKg}) {
  var idx = -1;
  for (var i = 0; i < thresholdsKg.length; i++) {
    if (oneRmKg + 1e-9 >= thresholdsKg[i]) idx = i;
  }
  final level = idx < 0 ? null : StrengthLevel.values[idx];
  final nextIdx = idx + 1;
  if (nextIdx >= thresholdsKg.length) {
    return StrengthResult(
      level: level,
      next: null,
      progress: 1,
      nextThresholdKg: null,
      beginnerThresholdKg: thresholdsKg.first,
    );
  }
  final lower = idx < 0 ? 0.0 : thresholdsKg[idx];
  final upper = thresholdsKg[nextIdx];
  final progress = ((oneRmKg - lower) / (upper - lower)).clamp(0.0, 1.0);
  return StrengthResult(
    level: level,
    next: StrengthLevel.values[nextIdx],
    progress: progress,
    nextThresholdKg: upper,
    beginnerThresholdKg: thresholdsKg.first,
  );
}
