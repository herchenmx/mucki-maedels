import 'package:material_ui/material_ui.dart';

import '../domain/exercise_settings.dart';
import '../domain/one_rep_max.dart';
import '../domain/weights.dart';
import 'kg_field.dart';

/// Bottom sheet to set the max: either a known 1RM or a recent heavy set.
/// Returns the updated [ExerciseSettings], or null if dismissed.
Future<ExerciseSettings?> showMaxSheet(
  BuildContext context, {
  required ExerciseSettings current,
  required bool perDumbbell,
}) {
  return showModalBottomSheet<ExerciseSettings>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _MaxSheet(current: current, perDumbbell: perDumbbell),
  );
}

class _MaxSheet extends StatefulWidget {
  const _MaxSheet({required this.current, required this.perDumbbell});

  final ExerciseSettings current;
  final bool perDumbbell;

  @override
  State<_MaxSheet> createState() => _MaxSheetState();
}

class _MaxSheetState extends State<_MaxSheet> {
  late bool _knowsOneRm;
  late final TextEditingController _oneRm;
  late final TextEditingController _weight;
  late final TextEditingController _reps;

  @override
  void initState() {
    super.initState();
    final c = widget.current;
    _knowsOneRm = !c.isEstimated;
    _oneRm = TextEditingController(text: !c.isEstimated && c.oneRmKg != null ? formatKg(c.oneRmKg!) : '');
    _weight = TextEditingController(text: c.heavyWeightKg == null ? '' : formatKg(c.heavyWeightKg!));
    _reps = TextEditingController(text: c.heavyReps?.toString() ?? '');
  }

  @override
  void dispose() {
    _oneRm.dispose();
    _weight.dispose();
    _reps.dispose();
    super.dispose();
  }

  double? get _oneRmValue {
    final v = parseKg(_oneRm.text);
    return v != null && v > 0 && v <= 1000 ? v : null;
  }

  ({double weight, int reps})? get _heavySet {
    final w = parseKg(_weight.text);
    final r = int.tryParse(_reps.text.trim());
    if (w == null || w <= 0 || w > 1000 || r == null || r < 1 || r > maxHeavySetReps) return null;
    return (weight: w, reps: r);
  }

  double? get _result {
    if (_knowsOneRm) return _oneRmValue;
    final h = _heavySet;
    return h == null ? null : estimateOneRepMax(h.weight, h.reps);
  }

  void _save() {
    if (_knowsOneRm) {
      final v = _oneRmValue;
      if (v == null) return;
      Navigator.of(context).pop(widget.current.withKnownOneRm(v));
    } else {
      final h = _heavySet;
      if (h == null) return;
      Navigator.of(context).pop(widget.current.withHeavySet(h.weight, h.reps));
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final unit = widget.perDumbbell ? 'kg per dumbbell' : 'kg';
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Your max', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('I know my 1RM')),
                ButtonSegment(value: false, label: Text('My last heavy set')),
              ],
              selected: {_knowsOneRm},
              onSelectionChanged: (s) => setState(() => _knowsOneRm = s.first),
            ),
            const SizedBox(height: 16),
            if (_knowsOneRm)
              KgField(
                controller: _oneRm,
                label: '1RM (heaviest single rep)',
                suffix: widget.perDumbbell ? 'kg each' : 'kg',
                autofocus: true,
                onChanged: (_) => setState(() {}),
              )
            else ...[
              KgField(
                controller: _weight,
                label: 'Weight you lifted',
                suffix: widget.perDumbbell ? 'kg each' : 'kg',
                autofocus: true,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              KgField(
                controller: _reps,
                label: 'Reps you managed (1–$maxHeavySetReps)',
                suffix: 'reps',
                integerOnly: true,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Text(
                'Include the bar, sled or carriage weight. A clean, hard set works best; '
                'estimates get shaky above $maxHeavySetReps reps.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                result == null ? 'Estimated 1RM: –' : 'Estimated 1RM: ${formatKg(result)} $unit',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: result == null ? null : _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}
