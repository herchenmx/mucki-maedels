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

  final SharedPreferences _prefs;
  List<Exercise> _custom = [];
  final Map<String, ExerciseSettings> _settings = {};
  int _modeIndex = 2;
  bool _modeChosen = false;
  bool _platesChosen = false;
  double? _bodyweightKg;
  List<double> _plates = List.of(plateSizesKg);

  List<Exercise> get customExercises => List.unmodifiable(_custom);
  List<Exercise> get allExercises => [...builtInExercises, ..._custom];
  int get modeIndex => _modeIndex;

  /// True once the user picked a mode or plates themselves (both have a default
  /// that is shown before that). Used to tick off the checklist on exercise pages.
  bool get modeChosen => _modeChosen;
  bool get platesChosen => _platesChosen;
  double? get bodyweightKg => _bodyweightKg;

  /// Plate sizes the lifter has (shared by all plate-loaded exercises).
  List<double> get plates => List.unmodifiable(_plates);
  PlateSet get plateSet => PlateSet(_plates);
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
    final rawPlates = _prefs.getStringList(_platesKey);
    _platesChosen = rawPlates != null;
    _modeChosen = _prefs.containsKey(_modeKey);
    if (rawPlates != null) {
      final parsed = rawPlates.map(double.tryParse).whereType<double>().where(plateSizesKg.contains).toSet();
      if (parsed.isNotEmpty) _plates = (parsed.toList()..sort());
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

  /// At least one plate size always stays selected.
  Future<void> setPlates(Iterable<double> sizes) async {
    final next = sizes.toSet().where(plateSizesKg.contains).toList()..sort();
    if (next.isEmpty) return;
    _plates = next;
    _platesChosen = true;
    notifyListeners();
    await _prefs.setStringList(_platesKey, next.map((e) => e.toString()).toList());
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
