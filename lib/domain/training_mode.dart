/// One stop on the 5-step training slider.
class TrainingMode {
  const TrainingMode({
    required this.name,
    required this.repMin,
    required this.repMax,
    required this.percentOfOneRm,
    required this.restSeconds,
  });

  final String name;
  final int repMin;
  final int repMax;

  /// Working weight as a fraction of 1RM (0.9 = 90%).
  final double percentOfOneRm;
  final int restSeconds;

  String get repsLabel => '$repMin–$repMax reps';
  String get percentLabel => '${(percentOfOneRm * 100).round()}% of 1RM';
  String get restLabel {
    final m = restSeconds ~/ 60;
    final s = restSeconds % 60;
    if (m == 0) return '${s}s rest';
    return s == 0 ? '$m min rest' : '$m:${s.toString().padLeft(2, '0')} min rest';
  }
}

/// Heaviest to lightest. Mode 1 uses 90%, not 100%: 3-5 reps at 100% of a
/// one-rep max is not possible.
const trainingModes = <TrainingMode>[
  TrainingMode(name: 'Max hypertrophy', repMin: 3, repMax: 5, percentOfOneRm: 0.90, restSeconds: 180),
  TrainingMode(name: 'Normal hypertrophy', repMin: 5, repMax: 8, percentOfOneRm: 0.85, restSeconds: 120),
  TrainingMode(name: 'Bodybuilding', repMin: 8, repMax: 12, percentOfOneRm: 0.70, restSeconds: 90),
  TrainingMode(name: 'Normal strength endurance', repMin: 12, repMax: 15, percentOfOneRm: 0.55, restSeconds: 60),
  TrainingMode(name: 'Max strength endurance', repMin: 15, repMax: 20, percentOfOneRm: 0.40, restSeconds: 30),
];
