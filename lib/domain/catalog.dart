import 'equipment.dart';
import 'exercise.dart';
import 'muscle_group.dart';

const _bar = Equipment.barbell;
const _db = Equipment.dumbbell;
const _smith = Equipment.smith;
const _sled = Equipment.plateLoaded;
const _machine = Equipment.machine;

Exercise _e(String family, String variant, Equipment eq, MuscleGroup m, {double? baseKg, List<double>? baseOptions}) {
  final name = variant.isEmpty ? family : '$family ($variant)';
  final id = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
  return Exercise(
    id: 'b-$id',
    name: name,
    family: family,
    equipment: eq,
    muscle: m,
    baseKg: baseKg,
    baseOptions: baseOptions,
  );
}

/// Built-in exercises. Lives in code (not storage) so app updates can add or
/// fix entries without touching what the user created.
final List<Exercise> builtInExercises = List.unmodifiable([
  _e('Squat', 'Olympic barbell', _bar, MuscleGroup.quadriceps),
  _e('Squat', 'Smith machine', _smith, MuscleGroup.quadriceps),
  _e('Squat', 'V-squat machine', _sled, MuscleGroup.quadriceps),
  _e('Squat', 'Hack squat machine', _sled, MuscleGroup.quadriceps),
  _e('Front squat', '', _bar, MuscleGroup.quadriceps),
  _e('Bulgarian split squat', '', _db, MuscleGroup.quadriceps),
  _e('Leg press', 'Seated / horizontal', _machine, MuscleGroup.quadriceps),
  _e('Leg press', 'Sled', _sled, MuscleGroup.quadriceps),
  _e('Leg extension', '', _machine, MuscleGroup.quadriceps),
  _e('Deadlift', 'Olympic barbell', _bar, MuscleGroup.lowerBack),
  _e('Deadlift', 'Smith machine', _smith, MuscleGroup.lowerBack),
  _e('Deadlift', 'Dumbbells', _db, MuscleGroup.lowerBack),
  _e('Sumo deadlift', '', _bar, MuscleGroup.glutes),
  _e('Trap-bar deadlift', '', _bar, MuscleGroup.quadriceps, baseKg: 25, baseOptions: [25, 20]),
  _e('Romanian deadlift', 'Olympic barbell', _bar, MuscleGroup.hamstrings),
  _e('Romanian deadlift', 'Smith machine', _smith, MuscleGroup.hamstrings),
  _e('Romanian deadlift', 'Dumbbells', _db, MuscleGroup.hamstrings),
  _e('Leg curl', '', _machine, MuscleGroup.hamstrings),
  _e('Hip thrust', 'Olympic barbell', _bar, MuscleGroup.glutes),
  _e('Hip thrust', 'Glute machine', _machine, MuscleGroup.glutes),
  _e('Hip thrust', 'Smith machine', _smith, MuscleGroup.glutes),
  _e('Cable kickback', '', _machine, MuscleGroup.glutes),
  _e('Hip abduction', '', _machine, MuscleGroup.abductors),
  _e('Calf raise', '', _machine, MuscleGroup.calves),
  _e('Lat pulldown', '', _machine, MuscleGroup.lats),
  _e('Barbell row', '', _bar, MuscleGroup.upperBack),
  _e('Seated cable row', '', _machine, MuscleGroup.upperBack),
  _e('Bench press', 'Olympic barbell', _bar, MuscleGroup.chest),
  _e('Bench press', 'Smith machine', _smith, MuscleGroup.chest),
  _e('Bench press', 'Dumbbells', _db, MuscleGroup.chest),
  _e('Incline bench press', '', _bar, MuscleGroup.chest),
  _e('Shoulder press', 'Olympic barbell', _bar, MuscleGroup.shoulders),
  _e('Shoulder press', 'Smith machine', _smith, MuscleGroup.shoulders),
  _e('Shoulder press', 'Dumbbells', _db, MuscleGroup.shoulders),
  _e('Lateral raise', '', _db, MuscleGroup.shoulders),
  _e('Face pull', '', _machine, MuscleGroup.shoulders),
  _e('Biceps curl', '', _db, MuscleGroup.biceps),
  _e('Triceps pushdown', '', _machine, MuscleGroup.triceps),
]);
