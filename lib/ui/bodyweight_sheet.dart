import 'package:material_ui/material_ui.dart';

import '../domain/weights.dart';
import 'app_sheet.dart';
import 'kg_field.dart';
import 'section_card.dart';

/// Ask for bodyweight (kept on this device, used for strength levels only).
Future<double?> showBodyweightSheet(BuildContext context, {double? current}) {
  return showAppSheet<double>(
    context,
    title: 'Your bodyweight',
    builder: (_) => _BodyweightSheet(current: current),
  );
}

class _BodyweightSheet extends StatefulWidget {
  const _BodyweightSheet({this.current});

  final double? current;

  @override
  State<_BodyweightSheet> createState() => _BodyweightSheetState();
}

class _BodyweightSheetState extends State<_BodyweightSheet> {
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
          style: helperStyle(context),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: value == null ? null : () => Navigator.of(context).pop(value),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
