import 'equipment.dart';
import 'weights.dart';

/// Plain-language breakdown of a total weight, in the terms the lifter acts on.
///
/// Plate-loaded equipment (bar, Smith, sleds): plates on ONE side, because that
/// is what you load. [platesText] says which plates make that side, e.g.
/// "20 kg + 1 kg". Other equipment with a base: base + plates. Dumbbells: per dumbbell.
String describeLoad({
  required double totalKg,
  required Equipment equipment,
  required double baseKg,
  String? platesText,
}) {
  if (equipment == Equipment.dumbbell) return 'per dumbbell';
  if (!equipment.hasBase) return '';
  final plates = totalKg - baseKg;

  if (equipment.usesPlates) {
    if (plates <= 0) return baseKg > 0 ? 'just the ${formatKg(baseKg)} kg base' : '';
    final side = '${formatKg(plates / 2)} kg per side';
    final detail = platesText == null || platesText.isEmpty ? '' : ' ($platesText)';
    if (baseKg <= 0) return '$side$detail';
    final word = equipment == Equipment.barbell ? 'bar' : 'base';
    return '${formatKg(baseKg)} kg $word + $side$detail';
  }

  if (baseKg <= 0) return '';
  if (plates <= 0) return 'just the ${formatKg(baseKg)} kg base';
  return '${formatKg(baseKg)} kg base + ${formatKg(plates)} kg plates';
}
