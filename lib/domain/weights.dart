import 'dart:math' as math;

import 'equipment.dart';
import 'training_mode.dart';

const _eps = 1e-9;

double floorToStep(double value, double step) => (value / step + _eps).floorToDouble() * step;

double roundToStep(double value, double step) => (value / step).roundToDouble() * step;

/// Working weight (true total, base included) for [mode].
///
/// 1RM and the result are totals. Rounding happens on the plate portion so the
/// result is always base + a whole number of plate steps, and never below the
/// empty bar / sled.
double workingWeightKg({
  required double oneRmKg,
  required TrainingMode mode,
  required Equipment equipment,
  required double baseKg,
}) {
  final base = equipment.hasBase ? baseKg : 0.0;
  final plates = math.max(0.0, oneRmKg * mode.percentOfOneRm - base);
  return base + roundToStep(plates, equipment.incrementKg);
}

/// "12.5", "20", "11.25": no trailing zeros, at most two decimals.
String formatKg(double kg) {
  var s = kg.toStringAsFixed(2);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}

/// Parses user input, accepting a decimal comma. Null when empty or invalid.
double? parseKg(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  if (v == null || v.isNaN || v.isInfinite) return null;
  return v;
}
