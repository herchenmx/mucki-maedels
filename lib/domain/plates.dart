import 'weights.dart';

/// Plate sizes (kg) a lifter can have, smallest to largest.
const plateSizesKg = <double>[0.25, 0.5, 1, 2.5, 5, 10, 15, 20, 25];

// Every size is a multiple of 0.25 kg, so work in whole quarter-kilos.
const _unitsPerKg = 4;
const _maxUnits = 1200; // 300 kg per side
const _unreachable = 1 << 30;

int _units(double kg) => (kg * _unitsPerKg).round();
double _kg(int units) => units / _unitsPerKg;

/// The plates the lifter owns. One plate of each size goes on each side,
/// and there are as many of each size as needed.
class PlateSet {
  PlateSet(Iterable<double> sizes)
    : sizesKg = (sizes.toSet().toList()..sort()),
      _coins = (sizes.map(_units).toSet().toList()..sort((a, b) => b.compareTo(a))) {
    _count = List.filled(_maxUnits + 1, _unreachable);
    _coin = List.filled(_maxUnits + 1, 0);
    _count[0] = 0;
    for (var u = 1; u <= _maxUnits; u++) {
      // Coins are tried largest first and only a strictly better count wins,
      // so ties go to the heavier plates.
      for (final c in _coins) {
        if (c <= u && _count[u - c] != _unreachable && _count[u - c] + 1 < _count[u]) {
          _count[u] = _count[u - c] + 1;
          _coin[u] = c;
        }
      }
    }
  }

  final List<double> sizesKg;
  final List<int> _coins;
  late final List<int> _count;
  late final List<int> _coin;

  bool _ok(int u) => u >= 0 && u <= _maxUnits && _count[u] != _unreachable;

  /// True when [perSideKg] can be built from these plates.
  bool canMake(double perSideKg) {
    final u = _units(perSideKg);
    return (perSideKg * _unitsPerKg - u).abs() < 1e-6 && _ok(u);
  }

  /// Closest makeable weight per side; a tie goes to the lighter one.
  double snapNearest(double perSideKg) {
    final u = _units(perSideKg).clamp(0, _maxUnits);
    for (var d = 0; d <= _maxUnits; d++) {
      if (_ok(u - d)) return _kg(u - d);
      if (_ok(u + d)) return _kg(u + d);
    }
    return 0;
  }

  /// Heaviest makeable weight per side that is not above [perSideKg].
  double snapDown(double perSideKg) {
    var u = (perSideKg * _unitsPerKg + 1e-9).floor().clamp(0, _maxUnits);
    while (u > 0 && !_ok(u)) {
      u--;
    }
    return _kg(u);
  }

  /// The fewest plates (heaviest first) that make [perSideKg], or null.
  List<double>? fewest(double perSideKg) {
    if (!canMake(perSideKg)) return null;
    var u = _units(perSideKg);
    final out = <double>[];
    while (u > 0) {
      out.add(_kg(_coin[u]));
      u -= _coin[u];
    }
    return out;
  }

  /// Up to [limit] ways to make [kg], fewest plates first. Each way lists the
  /// plates heaviest first.
  List<List<double>> waysToMake(double kg, {int limit = 3}) {
    final target = _units(kg);
    if (!canMake(kg) || target == 0) return const [];
    final maxDepth = _count[target] + 2;
    final found = <List<int>>[];
    final current = <int>[];

    void dfs(int remaining, int from) {
      if (remaining == 0) {
        found.add(List.of(current));
        return;
      }
      if (current.length >= maxDepth) return;
      for (var i = from; i < _coins.length; i++) {
        final c = _coins[i];
        if (c > remaining) continue;
        // Even the biggest remaining plate repeated cannot reach the target in time.
        if (remaining > c * (maxDepth - current.length)) break;
        current.add(c);
        dfs(remaining - c, i);
        current.removeLast();
      }
    }

    dfs(target, 0);
    found.sort((a, b) {
      if (a.length != b.length) return a.length.compareTo(b.length);
      for (var i = 0; i < a.length; i++) {
        if (a[i] != b[i]) return b[i].compareTo(a[i]);
      }
      return 0;
    });
    return [
      for (final w in found.take(limit)) [for (final c in w) _kg(c)],
    ];
  }
}

/// "20 kg + 1 kg + 0.25 kg", equal plates grouped: "2× 10 kg + 5 kg".
String formatPlates(List<double> plates) {
  final counts = <double, int>{};
  for (final p in plates) {
    counts[p] = (counts[p] ?? 0) + 1;
  }
  final sizes = counts.keys.toList()..sort((a, b) => b.compareTo(a));
  return sizes.map((s) => counts[s]! > 1 ? '${counts[s]}× ${formatKg(s)} kg' : '${formatKg(s)} kg').join(' + ');
}

/// "1× 10 kg", "1× 10 kg + 2× 5 kg": every size is counted, even a single plate.
String formatPlatesCounted(List<double> plates) {
  final counts = <double, int>{};
  for (final p in plates) {
    counts[p] = (counts[p] ?? 0) + 1;
  }
  final sizes = counts.keys.toList()..sort((a, b) => b.compareTo(a));
  return sizes.map((s) => '${counts[s]}× ${formatKg(s)} kg').join(' + ');
}

/// The ways to build [perSideKg] from the plates, fewest plates first:
/// "1× 10 kg or 2× 5 kg". Null when nothing is needed or it cannot be made.
String? plateOptions(PlateSet plates, double perSideKg, {int limit = 3}) {
  final ways = plates.waysToMake(perSideKg, limit: limit);
  if (ways.isEmpty) return null;
  return ways.map(formatPlatesCounted).join(' or ');
}

/// What to do on each side of the bar to go from one load to the next.
class PlateChange {
  const PlateChange(this.headline);

  /// "Add 5 kg per side (1× 5 kg or 2× 2.5 kg)".
  final String headline;
}

PlateChange describePlateChange({
  required double fromPerSideKg,
  required double toPerSideKg,
  required PlateSet plates,
}) {
  final from = plates.snapNearest(fromPerSideKg);
  final to = plates.snapNearest(toPerSideKg);
  if (to == 0 && from == 0) return const PlateChange('No plates, just the base');
  if (to == from) return const PlateChange('No change');

  final diff = (to - from).abs();
  final verb = to > from ? 'Add' : 'Remove';

  if (plates.canMake(diff)) {
    return PlateChange('$verb ${formatKg(diff)} kg per side (${plateOptions(plates, diff)})');
  }

  // The difference itself cannot be built from the plates (e.g. 10 -> 15 with
  // only 10 and 15 kg plates): swap plates instead.
  final onBar = [...plates.fewest(from) ?? <double>[]];
  final target = [...plates.fewest(to) ?? <double>[]];
  final removed = <double>[];
  for (final p in onBar) {
    if (!target.remove(p)) removed.add(p);
  }
  return PlateChange('Swap: remove ${formatPlatesCounted(removed)}, add ${formatPlatesCounted(target)} per side');
}
