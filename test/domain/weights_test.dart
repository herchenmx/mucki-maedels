import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/domain/equipment.dart';
import 'package:mucki_maedels/domain/load_description.dart';
import 'package:mucki_maedels/domain/one_rep_max.dart';
import 'package:mucki_maedels/domain/plates.dart';
import 'package:mucki_maedels/domain/training_mode.dart';
import 'package:mucki_maedels/domain/weights.dart';

void main() {
  group('one rep max', () {
    test('one rep is the 1RM itself', () => expect(estimateOneRepMax(60, 1), 60));
    test('Epley: 6 reps is x1.2', () => expect(estimateOneRepMax(50, 6), closeTo(60, 1e-9)));
    test('Epley: 10 reps is x1.333', () => expect(estimateOneRepMax(30, 10), closeTo(40, 1e-9)));
  });

  group('training modes', () {
    test('five modes from heavy to light', () {
      expect(trainingModes.length, 5);
      final pct = trainingModes.map((m) => m.percentOfOneRm).toList();
      expect(pct, [0.90, 0.85, 0.70, 0.55, 0.40]);
      expect(trainingModes.map((m) => m.restSeconds), [180, 120, 90, 60, 30]);
      expect(trainingModes.first.repsLabel, '3–5 reps');
      expect(trainingModes.last.repsLabel, '15–20 reps');
    });
    test('rest labels', () {
      expect(trainingModes[0].restLabel, '3 min rest');
      expect(trainingModes[2].restLabel, '1:30 min rest');
      expect(trainingModes[4].restLabel, '30s rest');
    });
  });

  group('working weight', () {
    test('rounds the plate part, keeps the base', () {
      // 1RM 100 at 85% = 85 -> plates 65 -> nearest 2.5 = 65 -> 85
      final w = workingWeightKg(
          oneRmKg: 100, mode: trainingModes[1], equipment: Equipment.barbell, baseKg: 20);
      expect(w, 85);
    });
    test('15 kg bar stays on base + plate steps', () {
      // 70 * 0.7 = 49 -> plates 34 -> nearest 2.5 = 35 -> 50
      final w = workingWeightKg(
          oneRmKg: 70, mode: trainingModes[2], equipment: Equipment.barbell, baseKg: 15);
      expect(w, 50);
    });
    test('never below the empty bar / sled', () {
      final w = workingWeightKg(
          oneRmKg: 40, mode: trainingModes[4], equipment: Equipment.barbell, baseKg: 20);
      expect(w, 20); // 40 * 0.4 = 16 < bar
    });
    test('dumbbells use no base', () {
      final w = workingWeightKg(
          oneRmKg: 20, mode: trainingModes[2], equipment: Equipment.dumbbell, baseKg: 50);
      expect(w, 14); // 14.0 on 2 kg steps
    });
  });

  group('plate-aware weights', () {
    final fives = PlateSet([5, 10, 20]);
    test('working weight snaps to a loadable weight', () {
      // 1RM 100 at 70% = 70 -> 25 per side; 5/10/20 can make 25 exactly.
      expect(
          workingWeightKg(oneRmKg: 100, mode: trainingModes[2], equipment: Equipment.barbell, baseKg: 20, plateSet: fives),
          70);
      // 1RM 80 at 70% = 56 -> plates 36 -> 35 on the 2.5 grid -> 17.5/side. 15 and 20
      // are equally close and a tie goes to the lighter one -> 15/side -> 50 total.
      expect(
          workingWeightKg(oneRmKg: 80, mode: trainingModes[2], equipment: Equipment.barbell, baseKg: 20, plateSet: fives),
          50);
    });
    test('dumbbells and machines ignore the plate set', () {
      expect(
          workingWeightKg(oneRmKg: 20, mode: trainingModes[2], equipment: Equipment.dumbbell, baseKg: 0, plateSet: fives),
          14);
    });
  });

  group('formatting and parsing', () {
    test('formatKg', () {
      expect(formatKg(20), '20');
      expect(formatKg(12.5), '12.5');
      expect(formatKg(11.25), '11.25');
      expect(formatKg(11.249), '11.25');
    });
    test('parseKg accepts a decimal comma', () {
      expect(parseKg('12,5'), 12.5);
      expect(parseKg(' 60 '), 60);
      expect(parseKg(''), isNull);
      expect(parseKg('abc'), isNull);
    });
  });

  group('describeLoad', () {
    test('barbell is described per side', () {
      expect(describeLoad(totalKg: 60, equipment: Equipment.barbell, baseKg: 20), '20 kg base + 20 kg per side');
      expect(describeLoad(totalKg: 42.5, equipment: Equipment.barbell, baseKg: 20), '20 kg base + 11.25 kg per side');
    });
    test('sleds and Smith are per side too', () {
      expect(describeLoad(totalKg: 117, equipment: Equipment.plateLoaded, baseKg: 50), '50 kg base + 33.5 kg per side');
      expect(describeLoad(totalKg: 30, equipment: Equipment.smith, baseKg: 10), '10 kg base + 10 kg per side');
    });
    test('selectorised machines stay base + plates', () {
      expect(describeLoad(totalKg: 80, equipment: Equipment.machine, baseKg: 30), '30 kg base + 50 kg plates');
    });
    test('plates in brackets', () {
      expect(
        describeLoad(totalKg: 62.5, equipment: Equipment.barbell, baseKg: 20, platesText: '20 kg + 1 kg + 0.25 kg'),
        '20 kg base + 21.25 kg per side (20 kg + 1 kg + 0.25 kg)',
      );
    });
    test('empty bar and dumbbells', () {
      expect(describeLoad(totalKg: 20, equipment: Equipment.barbell, baseKg: 20), 'just the 20 kg base');
      expect(describeLoad(totalKg: 12, equipment: Equipment.dumbbell, baseKg: 0), 'per dumbbell');
      expect(describeLoad(totalKg: 30, equipment: Equipment.machine, baseKg: 0), '');
    });
  });
}
