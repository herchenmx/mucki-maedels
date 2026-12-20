import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/catalog.dart';
import '../domain/exercise.dart';
import '../domain/exercise_settings.dart';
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

  final SharedPreferences _prefs;
  List<Exercise> _custom = [];
  final Map<String, ExerciseSettings> _settings = {};
  int _modeIndex = 2;
  double? _bodyweightKg;

  List<Exercise> get customExercises => List.unmodifiable(_custom);
  List<Exercise> get allExercises => [...builtInExercises, ..._custom];
  int get modeIndex => _modeIndex;
  double? get bodyweightKg => _bodyweightKg;
  TrainingMode get mode => trainingModes[_modeIndex];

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
    notifyListeners();
    await _prefs.setInt(_modeKey, _modeIndex);
  }

  Future<void> setBodyweight(double kg) async {
    _bodyweightKg = kg;
    notifyListeners();
    await _prefs.setDouble(_bodyweightKey, kg);
  }

  Future<void> saveSettings(String exerciseId, ExerciseSettings settings) async {
    _settings[exerciseId] = settings;
    notifyListeners();
    await _prefs.setString(
      _settingsKey,
      jsonEncode({for (final e in _settings.entries) e.key: e.value.toJson()}),
    );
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
    notifyListeners();
    await _prefs.setString(
      _settingsKey,
      jsonEncode({for (final e in _settings.entries) e.key: e.value.toJson()}),
    );
    await _persistCustom();
  }

  Future<void> _persistCustom() async {
    notifyListeners();
    await _prefs.setString(_customKey, jsonEncode(_custom.map((e) => e.toJson()).toList()));
  }
}
