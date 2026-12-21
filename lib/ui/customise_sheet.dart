import 'package:material_ui/material_ui.dart';

import '../domain/training_mode.dart';
import 'app_sheet.dart';
import 'kg_field.dart';
import 'section_card.dart';

/// Lets the user swap the mode's sets, reps and rest for their own numbers.
/// Returns the new tweaks ([ModeTweaks.none] = back to the mode), or null if dismissed.
Future<ModeTweaks?> showCustomiseSheet(
  BuildContext context, {
  required TrainingMode base,
  required TrainingMode current,
}) {
  return showAppSheet<ModeTweaks>(
    context,
    title: 'Customise your sets',
    builder: (_) => _CustomiseSheet(base: base, current: current),
  );
}

class _CustomiseSheet extends StatefulWidget {
  const _CustomiseSheet({required this.base, required this.current});

  final TrainingMode base;
  final TrainingMode current;

  @override
  State<_CustomiseSheet> createState() => _CustomiseSheetState();
}

class _CustomiseSheetState extends State<_CustomiseSheet> {
  late final _sets = TextEditingController(text: '${widget.current.sets}');
  late final _repMin = TextEditingController(text: '${widget.current.repMin}');
  late final _repMax = TextEditingController(text: '${widget.current.repMax}');
  late final _rest = TextEditingController(text: '${widget.current.restSeconds}');

  @override
  void dispose() {
    for (final c in [_sets, _repMin, _repMax, _rest]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _int(TextEditingController c, int max) {
    final v = int.tryParse(c.text.trim());
    return v != null && v > 0 && v <= max ? v : null;
  }

  ModeTweaks? get _value {
    final sets = _int(_sets, 20);
    final min = _int(_repMin, 100);
    final max = _int(_repMax, 100);
    final rest = _int(_rest, 3600);
    if (sets == null || min == null || max == null || rest == null || min > max) return null;
    final b = widget.base;
    // Only what differs from the mode counts as the user's own.
    return ModeTweaks(
      sets: sets == b.sets ? null : sets,
      repMin: min == b.repMin ? null : min,
      repMax: max == b.repMax ? null : max,
      restSeconds: rest == b.restSeconds ? null : rest,
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    final b = widget.base;
    void refresh(String _) => setState(() {});
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${b.name} gives ${b.sets} sets, ${b.repMin}–${b.repMax} reps and ${formatDuration(b.restSeconds)} rest. '
          'Change any of them. Once you do, you can set your own working weight too.',
          style: helperStyle(context),
        ),
        const SizedBox(height: 16),
        KgField(controller: _sets, label: 'Normal sets', suffix: 'sets', integerOnly: true, onChanged: refresh),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: KgField(
                controller: _repMin,
                label: 'Reps from',
                suffix: null,
                integerOnly: true,
                onChanged: refresh,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KgField(
                controller: _repMax,
                label: 'Reps to',
                suffix: null,
                integerOnly: true,
                onChanged: refresh,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        KgField(
          controller: _rest,
          label: 'Rest between sets',
          suffix: 'seconds',
          integerOnly: true,
          onChanged: refresh,
        ),
        if (int.tryParse(_repMin.text) != null &&
            int.tryParse(_repMax.text) != null &&
            int.parse(_repMin.text) > int.parse(_repMax.text)) ...[
          const SizedBox(height: 8),
          Text('"Reps from" cannot be above "Reps to".', style: helperStyle(context)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: value == null ? null : () => Navigator.of(context).pop(value),
          child: const Text('Save'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).pop(ModeTweaks.none),
          child: Text('Use the numbers of ${b.name}'),
        ),
      ],
    );
  }
}
