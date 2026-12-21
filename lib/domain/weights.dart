import 'dart:math' as math;

import 'equipment.dart';
import 'plates.dart';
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
  PlateSet? plateSet,
}) {
  final base = equipment.hasBase ? baseKg : 0.0;
  final plates = math.max(0.0, oneRmKg * mode.percentOfOneRm - base);
  var rounded = roundToStep(plates, equipment.incrementKg);
  // With limited plates, land on the closest weight that can be loaded.
  if (equipment.usesPlates && plateSet != null) rounded = plateSet.snapNearest(rounded / 2) * 2;
  return base + rounded;
}

/// The user's own working weight, moved to what the equipment can actually load:
/// never below the base, a whole plate step above it, and with limited plates the
/// closest weight that can be built.
double snapOwnWorkingKg({
  required double kg,
  required Equipment equipment,
  required double baseKg,
  PlateSet? plateSet,
}) {
  final base = equipment.hasBase ? baseKg : 0.0;
  var plates = roundToStep(math.max(0.0, kg - base), equipment.incrementKg);
  if (equipment.usesPlates && plateSet != null) plates = plateSet.snapNearest(plates / 2) * 2;
  return base + plates;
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
