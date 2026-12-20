enum Equipment {
  barbell('Barbell', 2.5, 20, [20, 15]),
  dumbbell('Dumbbell', 2, 0, []),
  machine('Machine', 1, 0, []),
  smith('Smith machine', 2.5, 10, [10]),
  plateLoaded('Plate-loaded machine', 2.5, 30, [30]);

  const Equipment(this.label, this.incrementKg, this.defaultBaseKg, this.baseOptions);

  final String label;

  /// Smallest weight step the lifter can add (for dumbbells: per dumbbell).
  final double incrementKg;

  /// Fixed weight that is always on the equipment before any plates: the empty
  /// bar, the Smith carriage, a sled. Editable per exercise.
  final double defaultBaseKg;

  /// Quick-pick values shown as chips when editing the base.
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
