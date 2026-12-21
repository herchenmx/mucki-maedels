import 'one_rep_max.dart';

/// What the user told the app about one exercise.
class ExerciseSettings {
  const ExerciseSettings({this.oneRmKg, this.baseKg, this.heavyWeightKg, this.heavyReps, this.levelGuess});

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

  bool get hasOneRm => oneRmKg != null;
  bool get isLevelGuess => levelGuess != null;
  bool get isEstimated => heavyWeightKg != null && heavyReps != null && heavyReps! > 1;

  ExerciseSettings withKnownOneRm(double kg) => ExerciseSettings(oneRmKg: kg, baseKg: baseKg);

  ExerciseSettings withHeavySet(double weightKg, int reps) => ExerciseSettings(
        oneRmKg: estimateOneRepMax(weightKg, reps),
        baseKg: baseKg,
        heavyWeightKg: weightKg,
        heavyReps: reps,
      );

  /// 1RM estimated from bodyweight and the level the user picked.
  ExerciseSettings withLevelGuess(double oneRmKg, int level) =>
      ExerciseSettings(oneRmKg: oneRmKg, baseKg: baseKg, levelGuess: level);

  ExerciseSettings withBase(double kg) => ExerciseSettings(
        oneRmKg: oneRmKg,
        baseKg: kg,
        heavyWeightKg: heavyWeightKg,
        heavyReps: heavyReps,
        levelGuess: levelGuess,
      );

  Map<String, Object?> toJson() => {
        'oneRmKg': oneRmKg,
        'baseKg': baseKg,
        'heavyWeightKg': heavyWeightKg,
        'heavyReps': heavyReps,
        'levelGuess': levelGuess,
      };

  factory ExerciseSettings.fromJson(Object? json) {
    if (json is! Map) return const ExerciseSettings();
    double? d(String k) => json[k] is num ? (json[k] as num).toDouble() : null;
    return ExerciseSettings(
      oneRmKg: d('oneRmKg'),
      baseKg: d('baseKg'),
      heavyWeightKg: d('heavyWeightKg'),
      heavyReps: json['heavyReps'] is num ? (json['heavyReps'] as num).toInt() : null,
      levelGuess: json['levelGuess'] is num ? (json['levelGuess'] as num).toInt() : null,
    );
  }
}
