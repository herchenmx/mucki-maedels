import 'package:material_ui/material_ui.dart';

import '../platform/platform.dart';

const updateBannerKey = ValueKey('update-banner');

/// Shows a bar below the app once a new version is waiting. It takes its own
/// space, so it never covers anything.
class UpdateLayer extends StatefulWidget {
  const UpdateLayer({super.key, required this.child});

  final Widget child;

  @override
  State<UpdateLayer> createState() => _UpdateLayerState();
}

class _UpdateLayerState extends State<UpdateLayer> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    platform.onUpdateReady(() {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Always a Column, so the app below keeps its state when the bar appears.
    return Column(
      children: [
        Expanded(child: widget.child),
        if (_ready)
          Material(
            key: updateBannerKey,
            color: scheme.secondary,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'New version available',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.onSecondary),
                      ),
                    ),
                    FilledButton(onPressed: platform.applyUpdate, child: const Text('Update')),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
