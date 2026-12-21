import 'package:material_ui/material_ui.dart';

import '../domain/weights.dart';
import 'app_sheet.dart';
import 'kg_field.dart';
import 'section_card.dart';

/// What the user chose in the working weight sheet. [kg] null = use the calculated weight.
class WorkingChoice {
  const WorkingChoice(this.kg);
  final double? kg;
}

/// Own working weight (total, base included). Only offered while sets, reps or
/// rest are customised. Returns null if dismissed.
Future<WorkingChoice?> showWorkingSheet(
  BuildContext context, {
  required double calculatedKg,
  required double currentKg,
}) {
  return showAppSheet<WorkingChoice>(
    context,
    title: 'Your working weight',
    builder: (_) => _WorkingSheet(calculatedKg: calculatedKg, currentKg: currentKg),
  );
}

class _WorkingSheet extends StatefulWidget {
  const _WorkingSheet({required this.calculatedKg, required this.currentKg});

  final double calculatedKg;
  final double currentKg;

  @override
  State<_WorkingSheet> createState() => _WorkingSheetState();
}

class _WorkingSheetState extends State<_WorkingSheet> {
  late final _controller = TextEditingController(text: formatKg(widget.currentKg));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? get _value {
    final v = parseKg(_controller.text);
    return v != null && v > 0 && v <= 1000 ? v : null;
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'The total weight on the equipment, base included. We calculated ${formatKg(widget.calculatedKg)} kg '
          'for your mode. If your equipment or plates cannot make your number exactly, we use the closest weight '
          'they can.',
          style: helperStyle(context),
        ),
        const SizedBox(height: 16),
        KgField(controller: _controller, label: 'Working weight', autofocus: true, onChanged: (_) => setState(() {})),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: value == null ? null : () => Navigator.of(context).pop(WorkingChoice(value)),
          child: const Text('Save'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).pop(const WorkingChoice(null)),
          child: Text('Use the calculated ${formatKg(widget.calculatedKg)} kg'),
        ),
      ],
    );
  }
}
