import 'package:material_ui/material_ui.dart';

import '../domain/weights.dart';
import 'app_sheet.dart';
import 'kg_field.dart';
import 'section_card.dart';

/// Enter the base weight of the equipment (what it weighs before any plates).
/// Nothing is pre-filled unless the user set it before; [options] are only
/// suggestions to tap. Returns the new base, or null if dismissed.
Future<double?> showBaseSheet(
  BuildContext context, {
  required double? current,
  required List<double> options,
}) {
  return showAppSheet<double>(
    context,
    title: 'Your equipment base weight',
    builder: (_) => _BaseSheet(current: current, options: options),
  );
}

class _BaseSheet extends StatefulWidget {
  const _BaseSheet({required this.current, required this.options});

  final double? current;
  final List<double> options;

  @override
  State<_BaseSheet> createState() => _BaseSheetState();
}

class _BaseSheetState extends State<_BaseSheet> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.current == null ? '' : formatKg(widget.current!));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? get _value {
    final v = parseKg(_controller.text);
    return v != null && v >= 0 && v <= 500 ? v : null;
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'What does your equipment weigh before any plates go on? Check it, because it differs '
          'from gym to gym. Enter 0 if nothing is on it.',
          style: helperStyle(context),
        ),
        if (widget.options.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              for (final o in widget.options)
                ChoiceChip(
                  label: Text('${formatKg(o)} kg'),
                  selected: value == o,
                  onSelected: (_) => setState(() => _controller.text = formatKg(o)),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        KgField(controller: _controller, label: 'Base weight', autofocus: true, onChanged: (_) => setState(() {})),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: value == null ? null : () => Navigator.of(context).pop(value),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
