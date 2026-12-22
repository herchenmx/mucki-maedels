import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Tests swap this to move time along.
DateTime Function() restClock = DateTime.now;

const restTimerKey = ValueKey('rest-timer');

/// The floating countdown after a set. It counts towards a fixed end time, so it
/// is still right after the phone was locked or the app was in the background.
class RestTimer extends StatefulWidget {
  const RestTimer({super.key, required this.endsAt, required this.onDone});

  final DateTime endsAt;
  final VoidCallback onDone;

  @override
  State<RestTimer> createState() => _RestTimerState();
}

class _RestTimerState extends State<RestTimer> {
  late final Timer _ticker;

  /// Whole seconds still to go, rounded up so it never shows 0 while running.
  int get _left => (widget.endsAt.difference(restClock()).inMilliseconds / 1000).ceil();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_left <= 0) {
        _ticker.cancel();
        widget.onDone();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final left = _left < 0 ? 0 : _left;
    final time = '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}';
    return Semantics(
      label: 'Rest timer $time',
      excludeSemantics: true,
      child: Material(
        key: restTimerKey,
        color: scheme.secondary,
        shape: const StadiumBorder(),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer_outlined, color: scheme.onSecondary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Rest $time',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: scheme.onSecondary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
