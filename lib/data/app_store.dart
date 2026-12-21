import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/catalog.dart';
import '../domain/exercise.dart';
import '../domain/exercise_settings.dart';
import '../domain/plates.dart';
import '../domain/training_mode.dart';

/// Everything the user entered, kept on this device (browser storage).
class AppStore extends ChangeNotifier {
  AppStore(this._prefs) {
    _loadAll();
  }

  static Future<AppStore> load() async => AppStore(await SharedPreferences.getInstance());

  static const _customKey = 'custom_exercises_v1';
  static const _settingsKey = 'exercise_settings_v1';
  static const _modeKey = 'training_mode_v1';
  static const _bodyweightKey = 'bodyweight_kg_v1';
  static const _platesKey = 'plates_available_v1';
  static const _tweaksKey = 'training_tweaks_v1';
  static const _doneKey = 'workout_done_v1';

  final SharedPreferences _prefs;
  List<Exercise> _custom = [];
  final Map<String, ExerciseSettings> _settings = {};
  int _modeIndex = 2;
  bool _modeChosen = false;
  ModeTweaks _tweaks = ModeTweaks.none;
  double? _bodyweightKg;
  List<double> _plates = [];

  /// Per exercise: the fingerprint of the workout and the ticked step ids.
  final Map<String, ({int sig, Map<String, int> done})> _done = {};

  List<Exercise> get customExercises => List.unmodifiable(_custom);
  List<Exercise> get allExercises => [...builtInExercises, ..._custom];
  int get modeIndex => _modeIndex;

  /// True once the user picked a mode themselves (there is a default that is
  /// shown before that). Used to tick off the checklist on exercise pages.
  bool get modeChosen => _modeChosen;

  /// No plates are assumed: until the user ticks at least one size, plate maths is blocked.
  bool get platesChosen => _plates.isNotEmpty;
  double? get bodyweightKg => _bodyweightKg;

  /// Plate sizes the lifter has (shared by all plate-loaded exercises). Empty until chosen.
  List<double> get plates => List.unmodifiable(_plates);
  PlateSet get plateSet => PlateSet(_plates);

  /// The mode with the user's own sets, reps and rest applied.
  TrainingMode get mode => baseMode.tweaked(_tweaks);

  /// The mode as the slider has it, without the user's own numbers.
  TrainingMode get baseMode => trainingModes[_modeIndex];
  ModeTweaks get tweaks => _tweaks;

  /// True while any of sets, reps or rest is the user's own. Only then can they
  /// set their own working weight too.
  bool get isCustomised => !_tweaks.isEmpty;

  ExerciseSettings settingsFor(String exerciseId) => _settings[exerciseId] ?? const ExerciseSettings();

  void _loadAll() {
    _custom = _decodeList(_prefs.getString(_customKey)).map(Exercise.fromJson).whereType<Exercise>().toList();
    final raw = _prefs.getString(_settingsKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((k, v) => _settings['$k'] = ExerciseSettings.fromJson(v));
        }
      } on FormatException {
        // Corrupt data: start clean rather than crash on launch.
      }
    }
    final rawPlates = _prefs.getStringList(_platesKey);
    _modeChosen = _prefs.containsKey(_modeKey);
    if (rawPlates != null) {
      final parsed = rawPlates.map(double.tryParse).whereType<double>().where(plateSizesKg.contains).toSet();
      _plates = parsed.toList()..sort();
    }
    try {
      final d = jsonDecode(_prefs.getString(_doneKey) ?? '{}');
      if (d is Map) {
        d.forEach((k, v) {
          if (v is Map && v['sig'] is int && (v['done'] is List || v['done'] is Map)) {
            final raw = v['done'];
            _done['$k'] = (
              sig: v['sig'] as int,
              done: raw is Map
                  ? {for (final e in raw.entries) '${e.key}': e.value is int ? e.value as int : 0}
                  : {for (final x in raw as List) '$x': 0},
            );
          }
        });
      }
    } on FormatException {
      // Corrupt data: forget the ticks.
    }
    try {
      final t = _prefs.getString(_tweaksKey);
      if (t != null) _tweaks = ModeTweaks.fromJson(jsonDecode(t));
    } on FormatException {
      // Corrupt data: use the mode's own numbers.
    }
    final bw = _prefs.getDouble(_bodyweightKey);
    if (bw != null && bw >= 20 && bw <= 400) _bodyweightKg = bw;
    final m = _prefs.getInt(_modeKey);
    if (m != null && m >= 0 && m < trainingModes.length) _modeIndex = m;
  }

  List<Object?> _decodeList(String? raw) {
    if (raw == null) return const [];
    try {
      final d = jsonDecode(raw);
      return d is List ? d : const [];
    } on FormatException {
      return const [];
    }
  }

  Future<void> setMode(int index) async {
    _modeIndex = index.clamp(0, trainingModes.length - 1);
    _modeChosen = true;
    notifyListeners();
    await _prefs.setInt(_modeKey, _modeIndex);
  }

  Future<void> setTweaks(ModeTweaks tweaks) async {
    _tweaks = tweaks;
    notifyListeners();
    await _prefs.setString(_tweaksKey, jsonEncode(tweaks.toJson()));
  }

  Future<void> setPlates(Iterable<double> sizes) async {
    final next = sizes.toSet().where(plateSizesKg.contains).toList()..sort();
    _plates = next;
    notifyListeners();
    await _prefs.setStringList(_platesKey, next.map((e) => e.toString()).toList());
  }

  Future<void> setBodyweight(double kg) async {
    _bodyweightKg = kg;
    notifyListeners();
    await _prefs.setDouble(_bodyweightKey, kg);
  }

  /// Ticked workout steps for [exerciseId]. Ticks made for a different workout
  /// (other max, mode, plates...) do not count.
  /// Ticked step id -> reps the user did (0 when the step has no reps to ask for).
  Map<String, int> doneSteps(String exerciseId, int sig) {
    final d = _done[exerciseId];
    return d != null && d.sig == sig ? Map.of(d.done) : <String, int>{};
  }

  /// Ticks a step, or unticks it when it is already ticked. [reps] is what the user did.
  Future<void> toggleStep(String exerciseId, int sig, String stepId, {int reps = 0}) async {
    final done = doneSteps(exerciseId, sig);
    if (done.remove(stepId) == null) done[stepId] = reps;
    _done[exerciseId] = (sig: sig, done: done);
    notifyListeners();
    await _persistDone();
  }

  Future<void> resetWorkout(String exerciseId) async {
    _done.remove(exerciseId);
    notifyListeners();
    await _persistDone();
  }

  Future<void> _persistDone() => _prefs.setString(
    _doneKey,
    jsonEncode({
      for (final e in _done.entries) e.key: {'sig': e.value.sig, 'done': e.value.done},
    }),
  );

  Future<void> saveSettings(String exerciseId, ExerciseSettings settings) async {
    _settings[exerciseId] = settings;
    notifyListeners();
    await _prefs.setString(_settingsKey, jsonEncode({for (final e in _settings.entries) e.key: e.value.toJson()}));
  }

  /// Returns the created exercise.
  Future<Exercise> addCustom(Exercise draft) async {
    final ex = Exercise(
      id: 'c-${DateTime.now().microsecondsSinceEpoch}',
      name: draft.name,
      equipment: draft.equipment,
      muscle: draft.muscle,
      baseKg: draft.baseKg,
      isCustom: true,
    );
    _custom = [..._custom, ex];
    await _persistCustom();
    return ex;
  }

  Future<void> updateCustom(Exercise updated) async {
    _custom = [for (final e in _custom) e.id == updated.id ? updated : e];
    await _persistCustom();
  }

  Future<void> deleteCustom(String id) async {
    _custom = _custom.where((e) => e.id != id).toList();
    _settings.remove(id);
    _done.remove(id);
    notifyListeners();
    await _prefs.setString(_settingsKey, jsonEncode({for (final e in _settings.entries) e.key: e.value.toJson()}));
    await _persistCustom();
  }

  Future<void> _persistCustom() async {
    notifyListeners();
    await _prefs.setString(_customKey, jsonEncode(_custom.map((e) => e.toJson()).toList()));
  }
}
