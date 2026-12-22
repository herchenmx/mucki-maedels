import 'package:material_ui/material_ui.dart';

import 'app_sheet.dart';
import 'kg_field.dart';
import 'section_card.dart';

/// Asks how many reps the user did in a set. The planned range comes as chips;
/// the field is for doing more or fewer. Returns the reps, or null if dismissed.
Future<int?> showRepsSheet(BuildContext context, {required int repMin, required int repMax}) {
  return showAppSheet<int>(
    context,
    title: 'How many reps did you do?',
    builder: (_) => _RepsSheet(repMin: repMin, repMax: repMax),
  );
}

class _RepsSheet extends StatefulWidget {
  const _RepsSheet({required this.repMin, required this.repMax});

  final int repMin;
  final int repMax;

  @override
  State<_RepsSheet> createState() => _RepsSheetState();
}

class _RepsSheetState extends State<_RepsSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? get _value {
    final v = int.tryParse(_controller.text.trim());
    return v != null && v > 0 && v <= 200 ? v : null;
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'The plan is ${widget.repMin == widget.repMax ? '${widget.repMin}' : '${widget.repMin}–${widget.repMax}'} reps. '
          'Tap what you did, or type a number if it was more or fewer.',
          style: helperStyle(context),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var r = widget.repMin; r <= widget.repMax; r++)
              ChoiceChip(
                label: Text('$r'),
                selected: value == r,
                onSelected: (_) => setState(() => _controller.text = '$r'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        KgField(
          controller: _controller,
          label: 'Reps',
          suffix: 'reps',
          integerOnly: true,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: value == null ? null : () => Navigator.of(context).pop(value),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
