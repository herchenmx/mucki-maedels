import 'package:material_ui/material_ui.dart';

import '../domain/weights.dart';
import 'kg_field.dart';

/// Edit the base weight (empty bar, carriage, sled). Returns the new base, or null.
Future<double?> showBaseDialog(
  BuildContext context, {
  required String title,
  required double current,
  required List<double> options,
}) {
  return showDialog<double>(
    context: context,
    builder: (_) => _BaseDialog(title: title, current: current, options: options),
  );
}

class _BaseDialog extends StatefulWidget {
  const _BaseDialog({required this.title, required this.current, required this.options});

  final String title;
  final double current;
  final List<double> options;

  @override
  State<_BaseDialog> createState() => _BaseDialogState();
}

class _BaseDialogState extends State<_BaseDialog> {
  late final TextEditingController _controller = TextEditingController(text: formatKg(widget.current));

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
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.options.isNotEmpty) ...[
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
            const SizedBox(height: 16),
          ],
          KgField(controller: _controller, label: 'Base weight', onChanged: (_) => setState(() {})),
          const SizedBox(height: 8),
          Text(
            'Sleds and carriages differ from gym to gym, so check yours. 0 means nothing is on it before the plates.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: value == null ? null : () => Navigator.of(context).pop(value),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
