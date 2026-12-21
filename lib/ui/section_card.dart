import 'package:material_ui/material_ui.dart';

/// Type scale used on every screen, so the hierarchy reads the same everywhere:
///
/// * section header: [sectionTitleStyle], the biggest text inside a card
/// * key value or instruction: [emphasisStyle], the ONE way to highlight
/// * supporting text: body; small print: [helperStyle]
TextStyle? sectionTitleStyle(BuildContext context) =>
    Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700);

TextStyle? emphasisStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .titleMedium
    ?.copyWith(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary);

TextStyle? helperStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .bodySmall
    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

/// A card with a header (and an optional action at its right) and content below.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.isError = false,
  });

  final String title;

  /// Red card for something the user must fix before the page can go on.
  final bool isError;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: isError ? scheme.errorContainer : null,
      shape: isError
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
              side: BorderSide(color: scheme.error, width: 2),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: sectionTitleStyle(context))),
                ?trailing,
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// The small "Edit" action every card uses.
class EditButton extends StatelessWidget {
  const EditButton({super.key, required this.onPressed, this.label = 'Edit'});

  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(onPressed: onPressed, icon: const Icon(Icons.edit, size: 18), label: Text(label));
  }
}
