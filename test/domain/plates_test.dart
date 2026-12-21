import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/domain/plates.dart';

final all = PlateSet(plateSizesKg);

void main() {
  group('fewest plates', () {
    test("the owner's example: 21.25 = 20 + 1 + 0.25", () {
      expect(all.fewest(21.25), [20, 1, 0.25]);
      expect(formatPlates(all.fewest(21.25)!), '20 kg + 1 kg + 0.25 kg');
    });
    test('groups equal plates', () {
      final tens = PlateSet([10, 5]);
      expect(formatPlates(tens.fewest(20)!), '2× 10 kg');
      expect(formatPlates([10, 5, 5]), '10 kg + 2× 5 kg');
    });
    test('prefers heavier plates on a tie', () {
      expect(all.fewest(30), [25, 5]);
    });
    test('zero needs no plates', () => expect(all.fewest(0), isEmpty));
    test('null when it cannot be made', () {
      expect(PlateSet([5, 10]).fewest(7.5), isNull);
      expect(PlateSet([5, 10]).canMake(7.5), isFalse);
      expect(PlateSet([5, 10]).canMake(15), isTrue);
    });
    test('only the plates you own', () {
      expect(PlateSet([2.5, 5, 10]).fewest(25), [10, 10, 5]);
    });
  });

  group('snapping', () {
    final fives = PlateSet([5, 10]);
    test('nearest, ties go lighter', () {
      expect(fives.snapNearest(7.5), 5);
      expect(fives.snapNearest(8), 10);
      expect(fives.snapNearest(12), 10);
      expect(fives.snapNearest(0), 0);
    });
    test('down', () {
      expect(fives.snapDown(9.9), 5);
      expect(fives.snapDown(10), 10);
      expect(fives.snapDown(4), 0);
    });
    test('every 1.25 step is loadable with the full set', () {
      for (var i = 0; i <= 80; i++) {
        expect(all.canMake(i * 1.25), isTrue, reason: '${i * 1.25}');
      }
    });
  });

  group('waysToMake', () {
    test('5 kg: a 5 plate, or 2x 2.5', () {
      final ways = all.waysToMake(5);
      expect(ways.first, [5]);
      expect(ways.map(formatPlates), contains('2× 2.5 kg'));
    });
    test('fewest first, all sum to the target', () {
      final ways = all.waysToMake(12.5, limit: 5);
      expect(ways.first, [10, 2.5]);
      for (final w in ways) {
        expect(w.fold<double>(0, (a, b) => a + b), 12.5);
      }
      for (var i = 1; i < ways.length; i++) {
        expect(ways[i].length, greaterThanOrEqualTo(ways[i - 1].length));
      }
    });
  });

  group('describePlateChange', () {
    test("owner's example: on 17.5, need 22.5 -> add 5 (or 2x 2.5)", () {
      final c = describePlateChange(fromPerSideKg: 17.5, toPerSideKg: 22.5, plates: all);
      expect(c.headline, startsWith('Add 5 kg per side (1× 5 kg or 2× 2.5 kg'));
    });
    test('from the empty bar', () {
      final c = describePlateChange(fromPerSideKg: 0, toPerSideKg: 12.5, plates: all);
      expect(c.headline, startsWith('Add 12.5 kg per side (1× 10 kg + 1× 2.5 kg'));
    });
    test('going down removes', () {
      final c = describePlateChange(fromPerSideKg: 20, toPerSideKg: 15, plates: all);
      expect(c.headline, startsWith('Remove 5 kg per side (1× 5 kg'));
    });
    test('same load', () {
      expect(describePlateChange(fromPerSideKg: 10, toPerSideKg: 10, plates: all).headline, 'No change');
      expect(describePlateChange(fromPerSideKg: 0, toPerSideKg: 0, plates: all).headline,
          'No plates, just the base');
    });
    test('a difference the plates cannot make becomes a swap', () {
      final c = describePlateChange(fromPerSideKg: 10, toPerSideKg: 15, plates: PlateSet([10, 15]));
      expect(c.headline, 'Swap: remove 1× 10 kg, add 1× 15 kg per side');
    });
    test('respects the plates you have', () {
      final c = describePlateChange(fromPerSideKg: 10, toPerSideKg: 15, plates: PlateSet([2.5, 10]));
      expect(c.headline, 'Add 5 kg per side (2× 2.5 kg)');
    });
  });
}
