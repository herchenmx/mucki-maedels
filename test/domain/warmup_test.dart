import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/domain/equipment.dart';
import 'package:mucki_maedels/domain/muscle_group.dart';
import 'package:mucki_maedels/domain/plates.dart';
import 'package:mucki_maedels/domain/warmup.dart';

List<double> weights(List<WarmupSet> s) => s.map((w) => w.weightKg).toList();

void main() {
  group('warmup count (decided on the total)', () {
    test('large muscles', () {
      expect(warmupSetCount(SizeCategory.large, 29.9), 1);
      expect(warmupSetCount(SizeCategory.large, 30), 2);
      expect(warmupSetCount(SizeCategory.large, 50), 3);
      expect(warmupSetCount(SizeCategory.large, 80), 4);
    });
    test('medium and small muscles share one table', () {
      for (final c in [SizeCategory.medium, SizeCategory.small]) {
        expect(warmupSetCount(c, 29.9), 0);
        expect(warmupSetCount(c, 30), 1);
        expect(warmupSetCount(c, 50), 2);
        expect(warmupSetCount(c, 80), 3);
      }
    });
  });

  group('suggestWarmups', () {
    test('no base: plain percentage ladder, floored to the step', () {
      // Large, 100 kg barbell, base 0 (e.g. custom barbell entered without a bar).
      final s = suggestWarmups(
          muscle: MuscleGroup.glutes, equipment: Equipment.machine, workingKg: 100, baseKg: 0);
      expect(weights(s), [30, 50, 70, 85]);
      expect(s.map((w) => w.reps), [12, 8, 4, 2]);
    });

    test('leg press: count on total, ladder on plates (Hevy reference case)', () {
      // 117 kg total, 50 kg sled -> 67 kg plates. Same numbers as the Hevy app's test.
      final s = suggestWarmups(
          muscle: MuscleGroup.quadriceps, equipment: Equipment.machine, workingKg: 117, baseKg: 50);
      expect(weights(s), [70, 83, 96, 106]);
      expect(s.every((w) => w.weightKg >= 50), isTrue);
    });

    test('warmups never sit below the base', () {
      final s = suggestWarmups(
          muscle: MuscleGroup.quadriceps, equipment: Equipment.machine, workingKg: 89, baseKg: 30);
      expect(s.length, 4);
      expect(s.first.weightKg, 47); // 30 + floor(59 * 0.30)
    });

    test('barbell: never lighter than the 20 kg bar, 2.5 kg steps', () {
      final s = suggestWarmups(
          muscle: MuscleGroup.quadriceps, equipment: Equipment.barbell, workingKg: 60, baseKg: 20);
      // 3 warmups on 40 kg of plates: 40/60/80% -> 16/24/32, floored to 2.5 -> 15/22.5/30, + 20
      expect(weights(s), [35, 42.5, 50]);
      expect(s.every((w) => w.weightKg >= 20), isTrue);
    });

    test('15 kg bar works on its own grid', () {
      final s = suggestWarmups(
          muscle: MuscleGroup.chest, equipment: Equipment.barbell, workingKg: 40, baseKg: 15);
      // medium, 40 kg -> 1 warmup: 60% of 25 plates = 15 -> floor to 2.5 = 15, + 15 base
      expect(weights(s), [30]);
    });

    test('empty bar as working weight needs no warmup', () {
      final s = suggestWarmups(
          muscle: MuscleGroup.quadriceps, equipment: Equipment.barbell, workingKg: 20, baseKg: 20);
      expect(s, isEmpty);
    });

    test('abs and forearms never get warmups', () {
      for (final m in [MuscleGroup.abdominals, MuscleGroup.forearms]) {
        expect(suggestWarmups(muscle: m, equipment: Equipment.machine, workingKg: 100, baseKg: 0), isEmpty);
      }
    });

    test('light small-muscle work needs none', () {
      final s = suggestWarmups(
          muscle: MuscleGroup.biceps, equipment: Equipment.dumbbell, workingKg: 10, baseKg: 0);
      expect(s, isEmpty);
    });

    test('dumbbells step in 2 kg and ignore any base', () {
      final s = suggestWarmups(
          muscle: MuscleGroup.shoulders, equipment: Equipment.dumbbell, workingKg: 40, baseKg: 99);
      // small, 40 -> 1 warmup: 60% of 40 = 24 -> 24
      expect(weights(s), [24]);
    });

    test('limited plates: warmups drop to a weight that can be loaded', () {
      // 60 kg working on a 20 kg bar -> 3 warmups on 40 kg of plates: 35 / 42.5 / 50.
      // With only 5/10/20 kg plates a side can only be 0, 5, 10, ... so 42.5 -> 40.
      final s = suggestWarmups(
        muscle: MuscleGroup.quadriceps,
        equipment: Equipment.barbell,
        workingKg: 60,
        baseKg: 20,
        plateSet: PlateSet([5, 10, 20]),
      );
      expect(weights(s), [30, 40, 50]);
      for (final w in s) {
        expect(PlateSet([5, 10, 20]).canMake((w.weightKg - 20) / 2), isTrue);
      }
    });
  });
}
