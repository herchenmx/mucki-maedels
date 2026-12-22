import 'package:material_ui/material_ui.dart';

import 'app_sheet.dart';

/// A small (i) that keeps explanations out of the way until asked for. The text
/// opens in the app's usual sheet, so tapping outside closes it.
class InfoButton extends StatelessWidget {
  const InfoButton({super.key, required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'About: $title',
      visualDensity: VisualDensity.compact,
      icon: const Icon(Icons.info_outline, size: 22),
      onPressed: () => showAppSheet<void>(
        context,
        title: title,
        builder: (_) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in paragraphs) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(p)),
          ],
        ),
      ),
    );
  }
}
