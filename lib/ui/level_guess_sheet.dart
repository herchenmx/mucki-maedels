import 'package:material_ui/material_ui.dart';

import '../domain/equipment.dart';
import '../domain/exercise.dart';
import '../domain/strength_level.dart';
import '../domain/weights.dart';
import 'app_sheet.dart';
import 'kg_field.dart';
import 'section_card.dart';

/// What the "I don't know" route gives back.
class LevelGuess {
  const LevelGuess({required this.bodyweightKg, required this.level, required this.oneRmKg});

  final double bodyweightKg;

  /// Index into [StrengthLevel.values].
  final int level;

  /// The estimated 1RM as stored for the exercise (per dumbbell for dumbbells).
  final double oneRmKg;
}

/// For people who do not know their max: they give their bodyweight and where
/// they think they are among the strength levels, and the 1RM is estimated from
/// the bodyweight-to-strength ratio of that level.
Future<LevelGuess?> showLevelGuessSheet(
  BuildContext context, {
  required Exercise exercise,
  required double? baseKg,
  required double? bodyweightKg,
  int? initialLevel,
}) {
  return showAppSheet<LevelGuess>(
    context,
    title: 'Not sure of your max?',
    builder: (_) => _LevelGuessSheet(
      exercise: exercise,
      baseKg: baseKg,
      bodyweightKg: bodyweightKg,
      initialLevel: initialLevel ?? 0,
    ),
  );
}

class _LevelGuessSheet extends StatefulWidget {
  const _LevelGuessSheet({
    required this.exercise,
    required this.baseKg,
    required this.bodyweightKg,
    required this.initialLevel,
  });

  final Exercise exercise;
  final double? baseKg;
  final double? bodyweightKg;
  final int initialLevel;

  @override
  State<_LevelGuessSheet> createState() => _LevelGuessSheetState();
}

class _LevelGuessSheetState extends State<_LevelGuessSheet> {
  late final TextEditingController _bodyweight = TextEditingController(
    text: widget.bodyweightKg == null ? '' : formatKg(widget.bodyweightKg!),
  );
  late int _level = widget.initialLevel;

  @override
  void dispose() {
    _bodyweight.dispose();
    super.dispose();
  }

  double? get _bodyweightValue {
    final v = parseKg(_bodyweight.text);
    return v != null && v >= 20 && v <= 400 ? v : null;
  }

  bool get _perDumbbell => widget.exercise.equipment == Equipment.dumbbell;

  double? get _oneRm {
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

  @override
  Widget build(BuildContext context) {
    final oneRm = _oneRm;
    final level = StrengthLevel.values[_level];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
        const SizedBox(height: 16),
        SheetResult(
          oneRm == null
              ? 'Estimated 1RM: –'
              : 'Estimated 1RM: ${formatKg(oneRm)} ${_perDumbbell ? 'kg per dumbbell' : 'kg'}',
        ),
        const SizedBox(height: 8),
        Text(
          'Only a starting point, based on typical strength levels. Enter your real max any time to replace it.',
          style: helperStyle(context),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: oneRm == null
              ? null
              : () => Navigator.of(context).pop(
                    LevelGuess(bodyweightKg: _bodyweightValue!, level: _level, oneRmKg: oneRm),
                  ),
          child: const Text('Use this estimate'),
        ),
      ],
    );
  }
}
