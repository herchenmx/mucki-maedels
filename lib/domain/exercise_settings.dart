import 'one_rep_max.dart';

/// What the user told the app about one exercise.
class ExerciseSettings {
  const ExerciseSettings({this.oneRmKg, this.baseKg, this.heavyWeightKg, this.heavyReps});

  /// Known or estimated 1RM, total weight (base included).
  final double? oneRmKg;

  /// The user's base for this exercise; null = use the exercise default.
  final double? baseKg;

  /// Set only when the 1RM was estimated from a heavy set, so editing can show
  /// the original numbers again.
  final double? heavyWeightKg;
  final int? heavyReps;

  bool get hasOneRm => oneRmKg != null;
  bool get isEstimated => heavyWeightKg != null && heavyReps != null && heavyReps! > 1;

  ExerciseSettings withKnownOneRm(double kg) => ExerciseSettings(oneRmKg: kg, baseKg: baseKg);

  ExerciseSettings withHeavySet(double weightKg, int reps) => ExerciseSettings(
        oneRmKg: estimateOneRepMax(weightKg, reps),
        baseKg: baseKg,
        heavyWeightKg: weightKg,
        heavyReps: reps,
      );

  ExerciseSettings withBase(double kg) => ExerciseSettings(
        oneRmKg: oneRmKg,
        baseKg: kg,
        heavyWeightKg: heavyWeightKg,
        heavyReps: heavyReps,
      );

  Map<String, Object?> toJson() => {
        'oneRmKg': oneRmKg,
        'baseKg': baseKg,
        'heavyWeightKg': heavyWeightKg,
        'heavyReps': heavyReps,
      };

  factory ExerciseSettings.fromJson(Object? json) {
    if (json is! Map) return const ExerciseSettings();
    double? d(String k) => json[k] is num ? (json[k] as num).toDouble() : null;
    return ExerciseSettings(
      oneRmKg: d('oneRmKg'),
      baseKg: d('baseKg'),
      heavyWeightKg: d('heavyWeightKg'),
      heavyReps: json['heavyReps'] is num ? (json['heavyReps'] as num).toInt() : null,
    );
  }
}
