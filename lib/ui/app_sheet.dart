import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// How many sheets are open. The floating feedback button hides while one is.
final ValueNotifier<int> openSheets = ValueNotifier<int>(0);

/// The ONE way to ask the user for something: a bottom sheet. Everything that
/// used to be a dialog or a plain bottom sheet goes through here, so they all
/// look and behave the same.
///
/// The sheet has a coloured border, the page behind it is darkened strongly and
/// blurred, so the sheet clearly stands out. Returns what the content pops.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) async {
  openSheets.value++;
  try {
    return await _show<T>(context, title: title, builder: builder);
  } finally {
    openSheets.value--;
  }
}

Future<T?> _show<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent, // the scrim is drawn (and blurred) below
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, _, _) => _SheetFrame(title: title, child: Builder(builder: builder)),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: FadeTransition(
                opacity: curved,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: ColoredBox(color: Colors.black.withValues(alpha: 0.7)),
                ),
              ),
            ),
          ),
          SlideTransition(
            position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
            child: child,
          ),
        ],
      );
    },
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final media = MediaQuery.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 640, maxHeight: media.size.height * 0.92),
        child: Material(
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
            side: BorderSide(color: scheme.primary, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + media.viewInsets.bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(title, style: theme.textTheme.headlineMedium)),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A highlighted result line inside a sheet ("Estimated 1RM: 60 kg").
class SheetResult extends StatelessWidget {
  const SheetResult(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(24)),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onPrimaryContainer,
            ),
      ),
    );
  }
}
