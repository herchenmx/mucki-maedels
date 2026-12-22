import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/data/app_store.dart';
import 'package:mucki_maedels/domain/equipment.dart';
import 'package:mucki_maedels/domain/exercise.dart';
import 'package:mucki_maedels/domain/exercise_settings.dart';
import 'package:mucki_maedels/domain/muscle_group.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppStore> freshStore([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return AppStore.load();
}

void main() {
  test('built-in catalog has unique ids and sane data', () async {
    final store = await freshStore();
    final ids = store.allExercises.map((e) => e.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(store.customExercises, isEmpty);
    expect(store.allExercises.length, greaterThan(30));
  });

  test('custom exercises persist across a restart', () async {
    final store = await freshStore();
    final created = await store.addCustom(const Exercise(
      id: '',
      name: 'Landmine press',
      equipment: Equipment.barbell,
      muscle: MuscleGroup.shoulders,
      baseKg: 15,
    ));
    expect(created.id, startsWith('c-'));
    expect(created.isCustom, isTrue);

    final prefs = await SharedPreferences.getInstance();
    final reloaded = AppStore(prefs);
    expect(reloaded.customExercises.single.name, 'Landmine press');
    expect(reloaded.customExercises.single.baseKg, 15);
    expect(reloaded.customExercises.single.muscle, MuscleGroup.shoulders);
  });

  test('settings and mode persist', () async {
    final store = await freshStore();
    await store.saveSettings('b-squat-olympic-barbell', const ExerciseSettings().withHeavySet(50, 6));
    await store.setMode('b-squat-olympic-barbell', 0);

    final reloaded = AppStore(await SharedPreferences.getInstance());
    final s = reloaded.settingsFor('b-squat-olympic-barbell');
    expect(s.oneRmKg, closeTo(60, 1e-9));
    expect(s.isEstimated, isTrue);
    expect(s.heavyWeightKg, 50);
    expect(s.heavyReps, 6);
    expect(reloaded.modeIndexFor('b-squat-olympic-barbell'), 0);
    expect(reloaded.settingsFor('b-squat-olympic-barbell').oneRmKg, isNotNull); // picking a mode keeps the rest
  });

  test('each exercise has its own mode', () async {
    final store = await freshStore();
    await store.setMode('b-front-squat', 4);
    expect(store.modeIndexFor('b-front-squat'), 4);
    expect(store.modeChosenFor('b-front-squat'), isTrue);
    expect(store.modeIndexFor('b-squat-olympic-barbell'), 2);
    expect(store.modeChosenFor('b-squat-olympic-barbell'), isFalse);
  });

  test('the app-wide mode of earlier versions stays the default', () async {
    final store = await freshStore({'training_mode_v1': 0});
    expect(store.modeIndexFor('b-front-squat'), 0);
    expect(store.modeChosenFor('b-front-squat'), isTrue);
    await store.setMode('b-front-squat', 4);
    expect(store.modeIndexFor('b-squat-olympic-barbell'), 0);
  });

  test('deleting a custom exercise also drops its settings', () async {
    final store = await freshStore();
    final ex = await store.addCustom(const Exercise(
      id: '',
      name: 'Zercher squat',
      equipment: Equipment.barbell,
      muscle: MuscleGroup.quadriceps,
    ));
    await store.saveSettings(ex.id, const ExerciseSettings(oneRmKg: 70));
    await store.deleteCustom(ex.id);

    final reloaded = AppStore(await SharedPreferences.getInstance());
    expect(reloaded.customExercises, isEmpty);
    expect(reloaded.settingsFor(ex.id).oneRmKg, isNull);
  });

  test('bodyweight persists', () async {
    final store = await freshStore();
    expect(store.bodyweightKg, isNull);
    await store.setBodyweight(55.5);
    expect(AppStore(await SharedPreferences.getInstance()).bodyweightKg, 55.5);
  });

  test('no plates by default; they persist and can be emptied again', () async {
    final store = await freshStore();
    expect(store.plates, isEmpty);
    expect(store.platesChosen, isFalse);
    await store.setPlates([5, 10, 20]);
    expect(AppStore(await SharedPreferences.getInstance()).plates, [5, 10, 20]);
    expect(AppStore(await SharedPreferences.getInstance()).platesChosen, isTrue);
    await store.setPlates([]);
    expect(store.plates, isEmpty);
    expect(AppStore(await SharedPreferences.getInstance()).plates, isEmpty);
    await store.setPlates([7, 5]); // 7 is not a plate size
    expect(store.plates, [5]);
  });

  test('corrupt stored data does not crash and falls back to defaults', () async {
    final store = await freshStore({
      'custom_exercises_v1': '{not json',
      'exercise_settings_v1': '[[[',
      'training_mode_v1': 99,
      'bodyweight_kg_v1': 5.0,
    });
    expect(store.customExercises, isEmpty);
    expect(store.modeIndexFor('b-squat-olympic-barbell'), 2);
    expect(store.bodyweightKg, isNull);
  });

  test('an unreadable custom entry is skipped, the rest are kept', () async {
    final store = await freshStore({
      'custom_exercises_v1':
          '[{"id":"c-1","name":"Good","equipment":"machine","muscle":"chest","baseKg":null},'
              '{"id":"c-2","name":"Bad","equipment":"spaceship","muscle":"chest"}]',
    });
    expect(store.customExercises.map((e) => e.name), ['Good']);
  });
}
