import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/catalog.dart';
import '../domain/exercise.dart';
import '../domain/exercise_settings.dart';
import '../domain/plates.dart';
import '../domain/training_mode.dart';
import 'backup.dart';

/// Everything the user entered, kept on this device (browser storage).
class AppStore extends ChangeNotifier {
  AppStore(this._prefs, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    _loadAll();
  }

  static Future<AppStore> load({DateTime Function()? clock}) async =>
      AppStore(await SharedPreferences.getInstance(), clock: clock);

  static const _customKey = 'custom_exercises_v1';
  static const _settingsKey = 'exercise_settings_v1';
  static const _modeKey = 'training_mode_v1';
  static const _bodyweightKey = 'bodyweight_kg_v1';
  static const _platesKey = 'plates_available_v1';
  static const _doneKey = 'workout_done_v1';
  static const _lastExportKey = 'backup_last_export_v1';
  static const _baselineKey = 'backup_baseline_v1';
  static const _remindAppKey = 'backup_remind_app_v1';
  static const _remindNotifyKey = 'backup_remind_notify_v1';
  static const _notifiedKey = 'backup_last_notified_v1';

  /// How often the user is reminded to back up.
  static const reminderInterval = Duration(days: 7);

  final DateTime Function() _clock;
  DateTime? _lastExport;
  late DateTime _baseline;
  bool _remindInApp = false;
  bool _remindNotify = false;
  DateTime? _lastNotified;

  final SharedPreferences _prefs;
  List<Exercise> _custom = [];
  final Map<String, ExerciseSettings> _settings = {};
  int _modeIndex = 2;
  bool _modeChosen = false;
  double? _bodyweightKg;
  List<double> _plates = [];

  /// Per exercise: the fingerprint of the workout and the ticked step ids.
  final Map<String, ({int sig, Map<String, int> done})> _done = {};

  List<Exercise> get customExercises => List.unmodifiable(_custom);
  List<Exercise> get allExercises => [...builtInExercises, ..._custom];
  /// Every exercise has its own mode. An exercise without one shows the default:
  /// Bodybuilding, or the app-wide choice saved by earlier versions of the app.
  int modeIndexFor(String exerciseId) => settingsFor(exerciseId).modeIndex ?? _modeIndex;

  /// True once the user picked a mode for this exercise (or app-wide, in an
  /// earlier version). Used to tick off the checklist on its page.
  bool modeChosenFor(String exerciseId) => settingsFor(exerciseId).modeIndex != null || _modeChosen;

  /// No plates are assumed: until the user ticks at least one size, plate maths is blocked.
  bool get platesChosen => _plates.isNotEmpty;
  double? get bodyweightKg => _bodyweightKg;

  /// Plate sizes the lifter has (shared by all plate-loaded exercises). Empty until chosen.
  List<double> get plates => List.unmodifiable(_plates);
  PlateSet get plateSet => PlateSet(_plates);

  /// The mode as this exercise's slider has it, without the user's own sets, reps
  /// and rest: see [modeFor].
  TrainingMode baseModeFor(String exerciseId) => trainingModes[modeIndexFor(exerciseId)];

  /// The mode with this exercise's own sets, reps and rest applied.
  TrainingMode modeFor(String exerciseId) => baseModeFor(exerciseId).tweaked(settingsFor(exerciseId).tweaks);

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
    _lastExport = DateTime.tryParse(_prefs.getString(_lastExportKey) ?? '');
    _lastNotified = DateTime.tryParse(_prefs.getString(_notifiedKey) ?? '');
    _remindInApp = _prefs.getBool(_remindAppKey) ?? false;
    _remindNotify = _prefs.getBool(_remindNotifyKey) ?? false;
    final baseline = DateTime.tryParse(_prefs.getString(_baselineKey) ?? '');
    _baseline = baseline ?? _clock();
    if (baseline == null) _prefs.setString(_baselineKey, _baseline.toIso8601String());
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

  Future<void> setMode(String exerciseId, int index) =>
      saveSettings(exerciseId, settingsFor(exerciseId).withMode(index.clamp(0, trainingModes.length - 1)));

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

  // ---- Backup ----

  /// When a backup last went all the way through (null = never).
  DateTime? get lastExport => _lastExport;

  /// Where the 7 days are counted from while there was no backup yet: the first start.
  DateTime get reminderBaseline => _baseline;
  DateTime? get lastNotified => _lastNotified;
  bool get remindInApp => _remindInApp;
  bool get remindNotify => _remindNotify;

  /// True once there is anything worth backing up.
  bool get hasData => !_snapshot().isEmpty;

  /// A backup is due when the last one (or the first start) is 7 days old and there is data.
  bool get backupDue {
    if (!hasData) return false;
    return _clock().difference(_lastExport ?? _baseline) >= reminderInterval;
  }

  Backup _snapshot() => Backup(
    settings: Map.of(_settings),
    customExercises: List.of(_custom),
    modeIndex: _modeChosen ? _modeIndex : null,
    bodyweightKg: _bodyweightKg,
    plates: List.of(_plates),
    done: Map.of(_done),
  );

  /// The backup file's text for what is stored right now.
  String exportJson() => _snapshot().encode(_clock());

  /// Call only once the file really went through (see SaveOutcome).
  Future<void> markExported() async {
    _lastExport = _clock();
    notifyListeners();
    await _prefs.setString(_lastExportKey, _lastExport!.toIso8601String());
  }

  Future<void> markNotified() async {
    _lastNotified = _clock();
    await _prefs.setString(_notifiedKey, _lastNotified!.toIso8601String());
  }

  Future<void> setReminders({bool? inApp, bool? notify}) async {
    if (inApp != null) _remindInApp = inApp;
    if (notify != null) _remindNotify = notify;
    notifyListeners();
    await _prefs.setBool(_remindAppKey, _remindInApp);
    await _prefs.setBool(_remindNotifyKey, _remindNotify);
  }

  /// Replaces everything the user entered with [backup]. Reminder settings stay.
  Future<void> restore(Backup backup) async {
    _settings
      ..clear()
      ..addAll(backup.settings);
    _custom = List.of(backup.customExercises);
    _done
      ..clear()
      ..addAll(backup.done);
    _plates = List.of(backup.plates);
    _bodyweightKg = backup.bodyweightKg;
    _modeChosen = backup.modeIndex != null;
    _modeIndex = backup.modeIndex ?? 2;
    notifyListeners();
    await _persistSettings();
    await _persistCustom();
    await _persistDone();
    await _prefs.setStringList(_platesKey, _plates.map((e) => e.toString()).toList());
    if (_bodyweightKg == null) {
      await _prefs.remove(_bodyweightKey);
    } else {
      await _prefs.setDouble(_bodyweightKey, _bodyweightKg!);
    }
    if (backup.modeIndex == null) {
      await _prefs.remove(_modeKey);
    } else {
      await _prefs.setInt(_modeKey, backup.modeIndex!);
    }
  }

  Future<void> _persistSettings() =>
      _prefs.setString(_settingsKey, jsonEncode({for (final e in _settings.entries) e.key: e.value.toJson()}));
}
