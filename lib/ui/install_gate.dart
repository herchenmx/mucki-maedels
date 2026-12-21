import 'package:material_ui/material_ui.dart';

import '../platform/platform.dart';
import 'centered_body.dart';
import 'section_card.dart';

/// In a normal browser tab this shows "install the app first" instead of the app.
/// A soft gate: "Continue in the browser anyway" always gets past it, so wrong
/// detection can never lock anyone out. From the home screen it shows the app straight away.
class InstallGate extends StatefulWidget {
  const InstallGate({super.key, required this.child});

  final Widget child;

  @override
  State<InstallGate> createState() => _InstallGateState();
}

class _InstallGateState extends State<InstallGate> {
  late final bool _installed = platform.isInstalled;
  bool _continueAnyway = false;
  bool _justInstalled = false;

  Future<void> _install() async {
    final ok = await platform.promptInstall();
    if (mounted && ok) setState(() => _justInstalled = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_installed || _continueAnyway) return widget.child;
    final theme = Theme.of(context);
    final kind = platform.installPlatform;
    final steps = switch (kind) {
      InstallPlatform.ios => const [
        'Tap the Share button (the square with an arrow pointing up). In some browsers it is in the ⋯ menu.',
        'Scroll down and tap "Add to Home Screen", then "Add".',
      ],
      InstallPlatform.android => const [
        'Open your browser menu (⋮ or ≡).',
        'Tap "Install app" or "Add to Home screen".',
      ],
      InstallPlatform.other => const ['Open your browser menu and choose "Install app" or "Add to Home Screen".'],
    };
    return Scaffold(
      body: SafeArea(
        child: CenteredBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
            children: [
              Text(
                'LIFT · LOG · LEVEL UP',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Text('Mucki Mädels', style: theme.textTheme.displayMedium?.copyWith(height: 1.0)),
              const SizedBox(height: 24),
              SectionCard(
                title: 'Install the app first',
                children: [
                  const Text(
                    'This app works best installed on your home screen. Install it now, then open it from its '
                    'new icon, not from this browser page.',
                  ),
                  const SizedBox(height: 12),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Do this before you enter anything: '),
                        TextSpan(
                          text: 'the installed app and this browser page keep separate data',
                          style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface),
                        ),
                        const TextSpan(text: ', so anything you type here will not show up in the app.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_justInstalled)
                    Text('Installed! Now open Mucki Mädels from your home screen.', style: emphasisStyle(context))
                  else ...[
                    if (platform.canPromptInstall) ...[
                      FilledButton.icon(
                        onPressed: _install,
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Install app'),
                      ),
                      const SizedBox(height: 16),
                      Text('Or by hand:', style: helperStyle(context)),
                    ],
                    for (var i = 0; i < steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${i + 1}.  ', style: emphasisStyle(context)),
                            Expanded(child: Text(steps[i])),
                          ],
                        ),
                      ),
                    if (kind == InstallPlatform.ios)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          "Can't find \"Add to Home Screen\"? Open this page in Safari and try again.",
                          style: helperStyle(context),
                        ),
                      ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: () => setState(() => _continueAnyway = true),
                  child: const Text('Continue in the browser anyway'),
                ),
              ),
              Text(
                'Data you save in the browser stays in the browser and is not carried over to the installed app. '
                'You can move it with Export and Import.',
                style: helperStyle(context),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
