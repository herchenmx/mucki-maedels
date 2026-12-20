import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Number input that accepts a decimal comma (phones in German show one).
class KgField extends StatelessWidget {
  const KgField({
    super.key,
    required this.controller,
    required this.label,
    this.suffix = 'kg',
    this.integerOnly = false,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? suffix;
  final bool integerOnly;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      keyboardType: TextInputType.numberWithOptions(decimal: !integerOnly),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(integerOnly ? r'[0-9]' : r'[0-9.,]')),
      ],
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
