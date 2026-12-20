/// How big a muscle group is. Drives the warmup count (and, later, the
/// strength-level ratios). Same grouping the Hevy watch app uses.
enum SizeCategory { large, medium, small }

enum MuscleGroup {
  quadriceps('Quadriceps', SizeCategory.large),
  hamstrings('Hamstrings', SizeCategory.large),
  glutes('Glutes', SizeCategory.large),
  lats('Lats', SizeCategory.large),
  upperBack('Upper back', SizeCategory.large),
  lowerBack('Lower back', SizeCategory.large),
  chest('Chest', SizeCategory.medium),
  traps('Traps', SizeCategory.medium),
  abductors('Abductors', SizeCategory.medium),
  adductors('Adductors', SizeCategory.medium),
  fullBody('Full body', SizeCategory.medium),
  shoulders('Shoulders', SizeCategory.small),
  biceps('Biceps', SizeCategory.small),
  triceps('Triceps', SizeCategory.small),
  calves('Calves', SizeCategory.small),
  abdominals('Abdominals', SizeCategory.small),
  forearms('Forearms', SizeCategory.small);

  const MuscleGroup(this.label, this.size);

  final String label;
  final SizeCategory size;

  /// Abs and forearms never get warmup sets.
  bool get skipsWarmup => this == abdominals || this == forearms;

  static MuscleGroup? byName(String? name) {
    for (final m in values) {
      if (m.name == name) return m;
    }
    return null;
  }
}
