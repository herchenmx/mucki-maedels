import 'equipment.dart';
import 'weights.dart';

/// Plain-language breakdown of a total weight, in the terms the lifter acts on.
///
/// Barbell with a known bar: plates on ONE end, because that is what you load.
/// Other equipment with a base: base + plates. Dumbbells: per dumbbell.
String describeLoad({
  required double totalKg,
  required Equipment equipment,
  required double baseKg,
}) {
  if (equipment == Equipment.dumbbell) return 'per dumbbell';
  if (!equipment.hasBase || baseKg <= 0) return '';
  final plates = totalKg - baseKg;
  if (plates <= 0) return 'just the ${formatKg(baseKg)} kg base';
  if (equipment == Equipment.barbell) {
    return '${formatKg(baseKg)} kg bar + ${formatKg(plates / 2)} kg per side';
  }
  return '${formatKg(baseKg)} kg base + ${formatKg(plates)} kg plates';
}
