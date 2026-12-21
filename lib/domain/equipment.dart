enum Equipment {
  barbell('Barbell', 2.5, [20, 15]),
  dumbbell('Dumbbell', 2, []),
  machine('Machine', 1, []),
  smith('Smith machine', 2.5, [10]),
  plateLoaded('Plate-loaded machine', 2.5, [30]);

  const Equipment(this.label, this.incrementKg, this.baseOptions);

  final String label;

  /// Smallest weight step the lifter can add (for dumbbells: per dumbbell).
  final double incrementKg;

  /// Quick-pick suggestions shown as chips when entering the base weight (the
  /// fixed weight on the equipment before any plates). Only suggestions: the
  /// base is never assumed, the user has to set it.
  final List<double> baseOptions;

  /// Dumbbells are the whole load, so they have no base.
  bool get hasBase => this != dumbbell;

  /// Loaded with plates on both sides (bar, Smith, plate-loaded machines).
  bool get usesPlates => this == barbell || this == smith || this == plateLoaded;

  static Equipment? byName(String? name) {
    for (final e in values) {
      if (e.name == name) return e;
    }
    return null;
  }
}
