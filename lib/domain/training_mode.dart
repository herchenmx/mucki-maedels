/// One stop on the 5-step training slider.
class TrainingMode {
  const TrainingMode({
    required this.name,
    required this.repMin,
    required this.repMax,
    required this.percentOfOneRm,
    required this.restSeconds,
    required this.sets,
    required this.goal,
  });

  final String name;

  /// What this mode is for, in plain words.
  final String goal;
  final int repMin;
  final int repMax;

  /// Working weight as a fraction of 1RM (0.9 = 90%).
  final double percentOfOneRm;
  final int restSeconds;

  /// Normal (working) sets after the warmups.
  final int sets;

  String get repsLabel => '$repMin–$repMax reps';
  String get percentLabel => '${(percentOfOneRm * 100).round()}% of 1RM';
  String get restLabel => '${formatDuration(restSeconds)} rest';
}

/// "30s", "1 min", "1:30 min".
String formatDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  if (m == 0) return '${s}s';
  return s == 0 ? '$m min' : '$m:${s.toString().padLeft(2, '0')} min';
}

/// Heaviest to lightest. Mode 1 uses 90%, not 100%: 3-5 reps at 100% of a
/// one-rep max is not possible.
const trainingModes = <TrainingMode>[
  TrainingMode(
    name: 'Max hypertrophy',
    repMin: 3,
    repMax: 5,
    percentOfOneRm: 0.90,
    restSeconds: 180,
    sets: 4,
    goal: 'Build muscle and strength together. Heavy weights for few reps with long rests, so every set is demanding.',
  ),
  TrainingMode(
    name: 'Normal hypertrophy',
    repMin: 5,
    repMax: 8,
    percentOfOneRm: 0.85,
    restSeconds: 120,
    sets: 4,
    goal: 'Build muscle size with solid strength gains. Moderately heavy weights, medium reps and longer rests.',
  ),
  TrainingMode(
    name: 'Bodybuilding',
    repMin: 8,
    repMax: 12,
    percentOfOneRm: 0.70,
    restSeconds: 90,
    sets: 3,
    goal: 'Classic muscle building. Moderate weights for 8–12 reps: enough load and enough volume to grow the muscle.',
  ),
  TrainingMode(
    name: 'Normal strength endurance',
    repMin: 12,
    repMax: 15,
    percentOfOneRm: 0.55,
    restSeconds: 60,
    sets: 3,
    goal: 'Train the muscle to keep working for longer. Lighter weights, more reps and shorter rests.',
  ),
  TrainingMode(
    name: 'Max strength endurance',
    repMin: 15,
    repMax: 20,
    percentOfOneRm: 0.40,
    restSeconds: 30,
    sets: 3,
    goal: 'Build maximum stamina in the muscle. Light weights, many reps and very short rests.',
  ),
];
