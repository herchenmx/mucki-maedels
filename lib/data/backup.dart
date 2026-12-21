import 'dart:convert';

import '../domain/exercise.dart';
import '../domain/exercise_settings.dart';
import '../domain/plates.dart';
import '../domain/training_mode.dart';

/// Thrown for a file that is not a usable backup. [message] is shown to the user.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);
  final String message;
  @override
  String toString() => message;
}

const backupAppId = 'mucki-maedels';
const backupVersion = 1;

/// Everything the user entered, as it goes into (and comes out of) a backup file.
/// Reminder settings are not part of it: they belong to the device.
class Backup {
  const Backup({
    required this.settings,
    required this.customExercises,
    required this.modeIndex,
    required this.bodyweightKg,
    required this.plates,
    required this.done,
    this.exportedAt,
  });

  final Map<String, ExerciseSettings> settings;
  final List<Exercise> customExercises;

  /// Null = the user never chose a mode.
  final int? modeIndex;
  final double? bodyweightKg;
  final List<double> plates;

  /// Exercise id -> (workout fingerprint, ticked step id -> reps).
  final Map<String, ({int sig, Map<String, int> done})> done;
  final DateTime? exportedAt;

  bool get isEmpty =>
      settings.isEmpty && customExercises.isEmpty && modeIndex == null && bodyweightKg == null && plates.isEmpty;

  String encode(DateTime now) => const JsonEncoder.withIndent('  ').convert({
    'app': backupAppId,
    'version': backupVersion,
    'exportedAt': now.toUtc().toIso8601String(),
    'data': {
      'exerciseSettings': {for (final e in settings.entries) e.key: e.value.toJson()},
      'customExercises': [for (final e in customExercises) e.toJson()],
      'trainingMode': modeIndex,
      'bodyweightKg': bodyweightKg,
      'plates': plates,
      'workoutDone': {
        for (final e in done.entries) e.key: {'sig': e.value.sig, 'done': e.value.done},
      },
    },
  });

  /// Reads a backup file. Anything that is not ours, or from a newer app, is refused;
  /// single broken entries are skipped rather than failing the whole file.
  static Backup parse(String text) {
    final Object? root;
    try {
      root = jsonDecode(text);
    } on FormatException {
      throw const BackupFormatException('This file is not a backup (it is not valid JSON).');
    }
    if (root is! Map || root['app'] != backupAppId) {
      throw const BackupFormatException('This file is not a Mucki Mädels backup.');
    }
    final version = root['version'];
    if (version is! int || version < 1) {
      throw const BackupFormatException('This backup has no valid version number.');
    }
    if (version > backupVersion) {
      throw const BackupFormatException('This backup was made by a newer version of the app. Update the app first.');
    }
    final data = root['data'];
    if (data is! Map) throw const BackupFormatException('This backup has no data in it.');

    final settings = <String, ExerciseSettings>{};
    final rawSettings = data['exerciseSettings'];
    if (rawSettings is Map) {
      rawSettings.forEach((k, v) => settings['$k'] = ExerciseSettings.fromJson(v));
    }
    final rawCustom = data['customExercises'];
    final custom = rawCustom is List ? rawCustom.map(Exercise.fromJson).whereType<Exercise>().toList() : <Exercise>[];
    final mode = data['trainingMode'];
    final bw = data['bodyweightKg'];
    final rawPlates = data['plates'];
    final plates = rawPlates is List
        ? (rawPlates.whereType<num>().map((e) => e.toDouble()).where(plateSizesKg.contains).toSet().toList()..sort())
        : <double>[];
    final done = <String, ({int sig, Map<String, int> done})>{};
    final rawDone = data['workoutDone'];
    if (rawDone is Map) {
      rawDone.forEach((k, v) {
        if (v is Map && v['sig'] is int && v['done'] is Map) {
          done['$k'] = (
            sig: v['sig'] as int,
            done: {for (final e in (v['done'] as Map).entries) '${e.key}': e.value is int ? e.value as int : 0},
          );
        }
      });
    }
    return Backup(
      settings: settings,
      customExercises: custom,
      modeIndex: mode is int && mode >= 0 && mode < trainingModes.length ? mode : null,
      bodyweightKg: bw is num && bw >= 20 && bw <= 400 ? bw.toDouble() : null,
      plates: plates,
      done: done,
      exportedAt: root['exportedAt'] is String ? DateTime.tryParse(root['exportedAt'] as String) : null,
    );
  }
}
