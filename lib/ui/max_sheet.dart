import 'package:material_ui/material_ui.dart';

import '../domain/equipment.dart';
import '../domain/exercise.dart';
import '../domain/exercise_settings.dart';
import '../domain/one_rep_max.dart';
import '../domain/strength_level.dart';
import '../domain/weights.dart';
import 'app_sheet.dart';
import 'kg_field.dart';
import 'section_card.dart';

/// How the user tells us their max.
enum MaxMethod { oneRm, heavySet, guess }

/// What the sheet gives back. [bodyweightKg] is only set for a guess.
class MaxResult {
  const MaxResult(this.settings, {this.bodyweightKg});

  final ExerciseSettings settings;
  final double? bodyweightKg;
}

/// Bottom sheet to set the max: a known 1RM, a recent heavy set, or (for people
/// who do not know) an estimate from bodyweight and strength level.
/// Returns null if dismissed.
Future<MaxResult?> showMaxSheet(
  BuildContext context, {
  required Exercise exercise,
  required ExerciseSettings current,
  required double? baseKg,
  required double? bodyweightKg,
  MaxMethod? method,
}) {
  return showAppSheet<MaxResult>(
    context,
    title: 'Your max',
    builder: (_) => _MaxSheet(
      exercise: exercise,
      current: current,
      baseKg: baseKg,
      bodyweightKg: bodyweightKg,
      method: method ??
          (current.isLevelGuess
              ? MaxMethod.guess
              : current.isEstimated
                  ? MaxMethod.heavySet
                  : MaxMethod.oneRm),
    ),
  );
}

class _MaxSheet extends StatefulWidget {
  const _MaxSheet({
    required this.exercise,
    required this.current,
    required this.baseKg,
    required this.bodyweightKg,
    required this.method,
  });

  final Exercise exercise;
  final ExerciseSettings current;
  final double? baseKg;
  final double? bodyweightKg;
  final MaxMethod method;

  @override
  State<_MaxSheet> createState() => _MaxSheetState();
}

class _MaxSheetState extends State<_MaxSheet> {
  late MaxMethod _method;
  late int _level;
  late final TextEditingController _bodyweight;
  late final TextEditingController _oneRm;
  late final TextEditingController _weight;
  late final TextEditingController _reps;

  @override
  void initState() {
    super.initState();
    final c = widget.current;
    _method = widget.method;
    _level = c.levelGuess ?? 0;
    _bodyweight = TextEditingController(text: widget.bodyweightKg == null ? '' : formatKg(widget.bodyweightKg!));
    // A level guess is not a known 1RM: leave the field empty.
    _oneRm = TextEditingController(
      text: !c.isEstimated && !c.isLevelGuess && c.oneRmKg != null ? formatKg(c.oneRmKg!) : '',
    );
    _weight = TextEditingController(text: c.heavyWeightKg == null ? '' : formatKg(c.heavyWeightKg!));
    _reps = TextEditingController(text: c.heavyReps?.toString() ?? '');
  }

  @override
  void dispose() {
    _oneRm.dispose();
    _weight.dispose();
    _reps.dispose();
    _bodyweight.dispose();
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

  bool get _perDumbbell => widget.exercise.equipment == Equipment.dumbbell;

  double? get _bodyweightValue {
    final v = parseKg(_bodyweight.text);
    return v != null && v >= 20 && v <= 400 ? v : null;
  }

  double? get _guessValue {
    final bw = _bodyweightValue;
    if (bw == null) return null;
    final total = oneRmForLevelKg(
      level: StrengthLevel.values[_level],
      size: widget.exercise.muscle.size,
      bodyweightKg: bw,
      equipment: widget.exercise.equipment,
      baseKg: widget.baseKg,
    );
    // Dumbbell levels are for the pair; the stored 1RM is per dumbbell.
    return _perDumbbell ? total / 2 : total;
  }

  double? get _result {
    switch (_method) {
      case MaxMethod.oneRm:
        return _oneRmValue;
      case MaxMethod.heavySet:
        final h = _heavySet;
        return h == null ? null : estimateOneRepMax(h.weight, h.reps);
      case MaxMethod.guess:
        return _guessValue;
    }
  }

  void _save() {
    final result = _result;
    if (result == null) return;
    final c = widget.current;
    Navigator.of(context).pop(switch (_method) {
      MaxMethod.oneRm => MaxResult(c.withKnownOneRm(result)),
      MaxMethod.heavySet => MaxResult(c.withHeavySet(_heavySet!.weight, _heavySet!.reps)),
      MaxMethod.guess => MaxResult(c.withLevelGuess(result, _level), bodyweightKg: _bodyweightValue),
    });
  }

  List<Widget> _guessInputs(BuildContext context) {
    final level = StrengthLevel.values[_level];
    return [
      const Text(
        'No problem. Tell me your bodyweight and where you think you are for this exercise, '
        'and I will estimate your max from that.',
      ),
      const SizedBox(height: 16),
      KgField(
        controller: _bodyweight,
        label: 'Your bodyweight',
        autofocus: true,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 16),
      Text('Where do you think you are?', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(level.label, style: emphasisStyle(context)),
      Slider(
        value: _level.toDouble(),
        min: 0,
        max: (StrengthLevel.values.length - 1).toDouble(),
        divisions: StrengthLevel.values.length - 1,
        label: level.label,
        semanticFormatterCallback: (v) => StrengthLevel.values[v.round()].label,
        onChanged: (v) => setState(() => _level = v.round()),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(StrengthLevel.values.first.label, style: helperStyle(context)),
          Text(StrengthLevel.values.last.label, style: helperStyle(context)),
        ],
      ),
      const SizedBox(height: 8),
      Text(level.description),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final unit = _perDumbbell ? 'kg per dumbbell' : 'kg';
    final suffix = _perDumbbell ? 'kg each' : 'kg';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<MaxMethod>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: MaxMethod.oneRm, label: Text('My 1RM')),
            ButtonSegment(value: MaxMethod.heavySet, label: Text('Heavy set')),
            ButtonSegment(value: MaxMethod.guess, label: Text('Not sure')),
          ],
          selected: {_method},
          onSelectionChanged: (s) => setState(() => _method = s.first),
        ),
        const SizedBox(height: 16),
        ...switch (_method) {
          MaxMethod.oneRm => [
              KgField(
                key: const ValueKey('one-rm'),
                controller: _oneRm,
                label: '1RM (heaviest single rep)',
                suffix: suffix,
                autofocus: true,
                onChanged: (_) => setState(() {}),
              ),
            ],
          MaxMethod.heavySet => [
              KgField(
                key: const ValueKey('heavy-weight'),
                controller: _weight,
                label: 'Weight you lifted',
                suffix: suffix,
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
                'Include the weight of the equipment itself (bar, sled, carriage). A clean, hard set works best; '
                'estimates get shaky above $maxHeavySetReps reps.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          MaxMethod.guess => _guessInputs(context),
        },
        const SizedBox(height: 16),
        SheetResult(result == null ? 'Estimated 1RM: –' : 'Estimated 1RM: ${formatKg(result)} $unit'),
        if (_method == MaxMethod.guess) ...[
          const SizedBox(height: 8),
          Text(
            'Only a starting point, based on typical strength levels. Enter your real max any time to replace it.',
            style: helperStyle(context),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: result == null ? null : _save,
          child: Text(_method == MaxMethod.guess ? 'Use this estimate' : 'Save'),
        ),
      ],
    );
  }
}
