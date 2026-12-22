import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/data/app_store.dart';
import 'package:mucki_maedels/data/backup.dart';
import 'package:mucki_maedels/domain/exercise_settings.dart';
import 'package:mucki_maedels/domain/training_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppStore> newStore(DateTime Function() clock, [Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return AppStore(await SharedPreferences.getInstance(), clock: clock);
}

void main() {
  var now = DateTime(2026, 12, 1, 10);
  DateTime clock() => now;
  setUp(() => now = DateTime(2026, 12, 1, 10));

  test('export then import brings everything back on a fresh device', () async {
    final a = await newStore(clock);
    await a.saveSettings(
      'b-squat-olympic-barbell',
      const ExerciseSettings(oneRmKg: 80, baseKg: 20, workingKg: 50, tweaks: ModeTweaks(sets: 5)),
    );
    await a.setMode('b-squat-olympic-barbell', 3);
    await a.setBodyweight(55);
    await a.setPlates([5, 10]);
    await a.toggleStep('b-squat-olympic-barbell', 42, 's3', reps: 13);
    final json = a.exportJson();

    final b = await newStore(clock);
    await b.restore(Backup.parse(json));
    final s = b.settingsFor('b-squat-olympic-barbell');
    expect([s.oneRmKg, s.baseKg, s.workingKg, s.tweaks.sets], [80, 20, 50, 5]);
    expect((b.modeIndexFor('b-squat-olympic-barbell'), b.modeChosenFor('b-squat-olympic-barbell')), (3, true));
    expect(b.bodyweightKg, 55);
    expect(b.plates, [5, 10]);
    expect(b.doneSteps('b-squat-olympic-barbell', 42), {'s3': 13});

    // ...and it is stored, so a restart still has it.
    final c = AppStore(await SharedPreferences.getInstance());
    expect(c.settingsFor('b-squat-olympic-barbell').oneRmKg, 80);
    expect(c.plates, [5, 10]);
  });

  test('import replaces what was there', () async {
    final a = await newStore(clock);
    await a.setBodyweight(70);
    final empty = Backup.parse((await newStore(clock)).exportJson());
    await a.restore(empty);
    expect(a.bodyweightKg, isNull);
    expect(a.modeChosenFor('b-squat-olympic-barbell'), isFalse);
  });

  test('files that are not ours are refused with a reason', () {
    expect(() => Backup.parse('hello'), throwsA(isA<BackupFormatException>()));
    expect(() => Backup.parse('{"app":"other","version":1,"data":{}}'), throwsA(isA<BackupFormatException>()));
    expect(
      () => Backup.parse('{"app":"mucki-maedels","version":99,"data":{}}'),
      throwsA(predicate((e) => e is BackupFormatException && e.message.contains('newer'))),
    );
    expect(() => Backup.parse('{"app":"mucki-maedels","version":1}'), throwsA(isA<BackupFormatException>()));
  });

  test('broken entries are skipped, not fatal', () {
    final b = Backup.parse(
      '{"app":"mucki-maedels","version":1,"data":{"exerciseSettings":{"x":5,"y":{"oneRmKg":60}},'
      '"trainingMode":9,"bodyweightKg":3,"plates":[5,7,"a"],"customExercises":[1,"b"]}}',
    );
    expect(b.settings['y']!.oneRmKg, 60);
    expect((b.modeIndex, b.bodyweightKg), (null, null));
    expect(b.plates, [5.0]);
    expect(b.customExercises, isEmpty);
  });

  group('reminder', () {
    test('nothing to back up, nothing due', () async {
      final s = await newStore(clock);
      now = now.add(const Duration(days: 30));
      expect(s.backupDue, isFalse);
    });

    test('due 7 days after the first start (no backup yet), then 7 days after each backup', () async {
      final s = await newStore(clock);
      await s.setBodyweight(55);
      now = now.add(const Duration(days: 6, hours: 23));
      expect(s.backupDue, isFalse);
      now = now.add(const Duration(hours: 2));
      expect(s.backupDue, isTrue);

      await s.markExported();
      expect(s.backupDue, isFalse);
      expect(s.lastExport, now);
      now = now.add(const Duration(days: 7));
      expect(s.backupDue, isTrue);
    });

    test('settings and the last export survive a restart; the start date is kept', () async {
      final s = await newStore(clock);
      await s.setReminders(inApp: true, notify: true);
      await s.markExported();
      now = now.add(const Duration(days: 3));
      final again = AppStore(await SharedPreferences.getInstance(), clock: clock);
      expect((again.remindInApp, again.remindNotify), (true, true));
      expect(again.lastExport, DateTime(2026, 12, 1, 10));
      expect(again.reminderBaseline, DateTime(2026, 12, 1, 10));
    });

    test('reminders are off until the user ticks them', () async {
      final s = await newStore(clock);
      expect((s.remindInApp, s.remindNotify), (false, false));
    });
  });
}
