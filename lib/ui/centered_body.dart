import 'package:material_ui/material_ui.dart';

/// Keeps content phone-width on wide screens (desktop browsers, tablets).
class CenteredBody extends StatelessWidget {
  const CenteredBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: child),
    );
  }
}
