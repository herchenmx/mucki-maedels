import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/domain/equipment.dart';
import 'package:mucki_maedels/domain/muscle_group.dart';
import 'package:mucki_maedels/domain/strength_level.dart';

List<double> thresholds(SizeCategory size, Equipment eq, {double bw = 55, double base = 0}) =>
    levelThresholdsKg(size: size, bodyweightKg: bw, equipment: eq, baseKg: base);

void main() {
  group('thresholds', () {
    test('large: 0.5x start, +0.4x per level', () {
      final t = thresholds(SizeCategory.large, Equipment.machine);
      expect(t[0], closeTo(27.5, 1e-9));
      expect(t[1], closeTo(49.5, 1e-9));
      expect(t[2], closeTo(71.5, 1e-9));
      expect(t[3], closeTo(93.5, 1e-9));
      expect(t[4], closeTo(115.5, 1e-9));
    });
    test('medium: 0.3x start, +0.25x per level', () {
      final t = thresholds(SizeCategory.medium, Equipment.machine, bw: 60);
      expect(t, [18, 33, 48, 63, 78].map((e) => closeTo(e, 1e-9)).toList());
    });
    test('small: 0.2x start, +0.15x per level', () {
      final t = thresholds(SizeCategory.small, Equipment.dumbbell, bw: 60);
      expect(t, [12, 21, 30, 39, 48].map((e) => closeTo(e, 1e-9)).toList());
    });
    test('a base that is already below every level changes nothing', () {
      expect(thresholds(SizeCategory.large, Equipment.barbell, base: 20),
          thresholds(SizeCategory.large, Equipment.machine));
    });
    test('floored at the bar, levels stay at least one plate step apart', () {
      // small, 55 kg: raw 11 / 19.25 / 27.5 / 35.75 / 44 -> bar 20, then +2.5 steps.
      final t = thresholds(SizeCategory.small, Equipment.barbell, base: 20);
      expect(t, [20, 22.5, 27.5, 35.75, 44].map((e) => closeTo(e, 1e-9)).toList());
    });
    test('no floor for equipment without a base', () {
      final t = thresholds(SizeCategory.small, Equipment.dumbbell, base: 99);
      expect(t.first, closeTo(11, 1e-9));
    });
    test('a 15 kg bar is the floor when it is the one in use', () {
      final t = thresholds(SizeCategory.small, Equipment.barbell, bw: 50, base: 15);
      expect(t.first, 15); // raw 10 -> floored to the 15 kg bar
    });
  });

  group('classify', () {
    final large = thresholds(SizeCategory.large, Equipment.barbell, base: 20);

    test('55 kg bodyweight, 60 kg squat: between novice and intermediate', () {
      final r = classifyStrength(oneRmKg: 60, thresholdsKg: large);
      expect(r.level, StrengthLevel.novice);
      expect(r.next, StrengthLevel.intermediate);
      expect(r.nextThresholdKg, closeTo(71.5, 1e-9));
      expect(r.progress, closeTo((60 - 49.5) / (71.5 - 49.5), 1e-9));
    });
    test('exactly on a threshold counts as that level', () {
      expect(classifyStrength(oneRmKg: 49.5, thresholdsKg: large).level, StrengthLevel.novice);
    });
    test('below beginner when under the first threshold', () {
      final r = classifyStrength(
          oneRmKg: 20, thresholdsKg: thresholds(SizeCategory.large, Equipment.machine));
      expect(r.level, isNull);
      expect(r.next, StrengthLevel.beginner);
      expect(r.beginnerThresholdKg, closeTo(27.5, 1e-9));
    });
    test('elite has no next level', () {
      final r = classifyStrength(oneRmKg: 200, thresholdsKg: large);
      expect(r.level, StrengthLevel.elite);
      expect(r.next, isNull);
      expect(r.progress, 1);
    });
    test('the empty bar on a light small-muscle lift is beginner, not novice', () {
      final t = thresholds(SizeCategory.small, Equipment.barbell, base: 20);
      expect(classifyStrength(oneRmKg: 20, thresholdsKg: t).level, StrengthLevel.beginner);
    });
  });

  group('level to 1RM (the "I don\'t know" route)', () {
    double oneRm(StrengthLevel l, {SizeCategory size = SizeCategory.large, Equipment eq = Equipment.machine, double? base}) =>
        oneRmForLevelKg(level: l, size: size, bodyweightKg: 55, equipment: eq, baseKg: base);

    test('matches the bodyweight ratio of the level, rounded to 0.5 kg', () {
      expect(oneRm(StrengthLevel.beginner), 27.5); // 55 x 0.5
      expect(oneRm(StrengthLevel.intermediate), 71.5); // 55 x 1.3
      expect(oneRm(StrengthLevel.elite, size: SizeCategory.small), 44.0); // 55 x 0.8
      expect(oneRm(StrengthLevel.novice, size: SizeCategory.medium), 30.5); // 55 x 0.55 = 30.25, rounded to 0.5
    });

    test('is consistent with classifying it again', () {
      for (final l in StrengthLevel.values) {
        final kg = oneRm(l);
        final t = thresholds(SizeCategory.large, Equipment.machine);
        expect(classifyStrength(oneRmKg: kg, thresholdsKg: t).level, l, reason: l.label);
      }
    });

    test('never below the equipment base once it is known', () {
      expect(oneRm(StrengthLevel.beginner, size: SizeCategory.small, eq: Equipment.barbell, base: 20), 20);
      expect(oneRm(StrengthLevel.beginner, size: SizeCategory.small, eq: Equipment.barbell), 11); // base unknown: no floor
    });
  });
}
