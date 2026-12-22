import 'one_rep_max.dart';
import 'training_mode.dart';

/// What the user told the app about one exercise.
class ExerciseSettings {
  const ExerciseSettings({
    this.oneRmKg,
    this.baseKg,
    this.heavyWeightKg,
    this.heavyReps,
    this.levelGuess,
    this.workingKg,
    this.tweaks = ModeTweaks.none,
    this.modeIndex,
  });

  /// Known or estimated 1RM, total weight (base included).
  final double? oneRmKg;

  /// The user's base weight for this exercise; null = not set yet (never assumed).
  final double? baseKg;

  /// Set only when the 1RM was estimated from the user's own idea of their
  /// strength level (index into StrengthLevel.values) instead of a real max.
  final int? levelGuess;

  /// Set only when the 1RM was estimated from a heavy set, so editing can show
  /// the original numbers again.
  final double? heavyWeightKg;
  final int? heavyReps;

  /// The user's own working weight (total, base included). Only used while they
  /// have customised sets, reps or rest; null = use the calculated one.
  final double? workingKg;

  /// The user's own sets, reps and rest for this exercise (null fields = the mode's).
  final ModeTweaks tweaks;

  /// This exercise's training mode (index into trainingModes); null = not picked here.
  final int? modeIndex;

  bool get isCustomised => !tweaks.isEmpty;

  bool get hasOneRm => oneRmKg != null;
  bool get isLevelGuess => levelGuess != null;
  bool get isEstimated => heavyWeightKg != null && heavyReps != null && heavyReps! > 1;

  ExerciseSettings withKnownOneRm(double kg) =>
      ExerciseSettings(oneRmKg: kg, baseKg: baseKg, workingKg: workingKg, tweaks: tweaks, modeIndex: modeIndex);

  ExerciseSettings withHeavySet(double weightKg, int reps) => ExerciseSettings(
    oneRmKg: estimateOneRepMax(weightKg, reps),
    baseKg: baseKg,
    workingKg: workingKg,
    tweaks: tweaks,
    modeIndex: modeIndex,
    heavyWeightKg: weightKg,
    heavyReps: reps,
  );

  /// 1RM estimated from bodyweight and the level the user picked.
  ExerciseSettings withLevelGuess(double oneRmKg, int level) =>
      ExerciseSettings(oneRmKg: oneRmKg, baseKg: baseKg, levelGuess: level, workingKg: workingKg, tweaks: tweaks, modeIndex: modeIndex);

  ExerciseSettings withBase(double kg) => ExerciseSettings(
    oneRmKg: oneRmKg,
    baseKg: kg,
    heavyWeightKg: heavyWeightKg,
    heavyReps: heavyReps,
    levelGuess: levelGuess,
    workingKg: workingKg,
    tweaks: tweaks,
    modeIndex: modeIndex,
  );

  /// Own working weight, or null to go back to the calculated one.
  ExerciseSettings withWorking(double? kg) => ExerciseSettings(
    oneRmKg: oneRmKg,
    baseKg: baseKg,
    heavyWeightKg: heavyWeightKg,
    heavyReps: heavyReps,
    levelGuess: levelGuess,
    workingKg: kg,
    tweaks: tweaks,
    modeIndex: modeIndex,
  );

  /// Own sets, reps and rest for this exercise ([ModeTweaks.none] = the mode's).
  ExerciseSettings withTweaks(ModeTweaks t) => ExerciseSettings(
    oneRmKg: oneRmKg,
    baseKg: baseKg,
    heavyWeightKg: heavyWeightKg,
    heavyReps: heavyReps,
    levelGuess: levelGuess,
    workingKg: workingKg,
    tweaks: t,
    modeIndex: modeIndex,
  );

  ExerciseSettings withMode(int index) => ExerciseSettings(
    oneRmKg: oneRmKg,
    baseKg: baseKg,
    heavyWeightKg: heavyWeightKg,
    heavyReps: heavyReps,
    levelGuess: levelGuess,
    workingKg: workingKg,
    tweaks: tweaks,
    modeIndex: index,
  );

  Map<String, Object?> toJson() => {
    'oneRmKg': oneRmKg,
    'baseKg': baseKg,
    'heavyWeightKg': heavyWeightKg,
    'heavyReps': heavyReps,
    'levelGuess': levelGuess,
    'workingKg': workingKg,
    'tweaks': tweaks.isEmpty ? null : tweaks.toJson(),
    'modeIndex': modeIndex,
  };

  factory ExerciseSettings.fromJson(Object? json) {
    if (json is! Map) return const ExerciseSettings();
    double? d(String k) => json[k] is num ? (json[k] as num).toDouble() : null;
    final mode = json['modeIndex'];
    return ExerciseSettings(
      oneRmKg: d('oneRmKg'),
      baseKg: d('baseKg'),
      heavyWeightKg: d('heavyWeightKg'),
      heavyReps: json['heavyReps'] is num ? (json['heavyReps'] as num).toInt() : null,
      levelGuess: json['levelGuess'] is num ? (json['levelGuess'] as num).toInt() : null,
      workingKg: d('workingKg'),
      tweaks: ModeTweaks.fromJson(json['tweaks']),
      modeIndex: mode is int && mode >= 0 && mode < trainingModes.length ? mode : null,
    );
  }
}
