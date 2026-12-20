import 'package:material_ui/material_ui.dart';

import '../domain/weights.dart';
import 'kg_field.dart';

/// Ask for bodyweight (kept on this device, used for strength levels only).
Future<double?> showBodyweightDialog(BuildContext context, {double? current}) {
  return showDialog<double>(context: context, builder: (_) => _BodyweightDialog(current: current));
}

class _BodyweightDialog extends StatefulWidget {
  const _BodyweightDialog({this.current});

  final double? current;

  @override
  State<_BodyweightDialog> createState() => _BodyweightDialogState();
}

class _BodyweightDialogState extends State<_BodyweightDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.current == null ? '' : formatKg(widget.current!));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? get _value {
    final v = parseKg(_controller.text);
    return v != null && v >= 20 && v <= 400 ? v : null;
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return AlertDialog(
      title: const Text('Your bodyweight'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KgField(
            controller: _controller,
            label: 'Bodyweight',
            autofocus: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Text(
            'Stays on this device. Used only to place your max among the strength levels.',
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
