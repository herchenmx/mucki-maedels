import 'package:material_ui/material_ui.dart';

import '../feedback/feedback_address.dart';
import '../platform/platform.dart';
import 'app_sheet.dart';
import 'section_card.dart';

const feedbackBubbleKey = ValueKey('feedback-bubble');

/// Puts a round speech-bubble button in the top right corner of every screen.
/// It hides while a sheet is open, so it never sits on top of the blurred backdrop.
class FeedbackLayer extends StatelessWidget {
  const FeedbackLayer({super.key, required this.navigatorKey, required this.child});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        child,
        Positioned(
          top: top + 14,
          right: 16,
          child: ValueListenableBuilder<int>(
            valueListenable: openSheets,
            builder: (context, open, _) => open > 0
                ? const SizedBox.shrink()
                : Semantics(
                    button: true,
                    label: 'Send feedback',
                    child: Material(
                      key: feedbackBubbleKey,
                      color: scheme.primary,
                      shape: const CircleBorder(),
                      elevation: 3,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          final ctx = navigatorKey.currentContext;
                          if (ctx != null) showFeedbackSheet(ctx);
                        },
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(Icons.chat_bubble_outline, color: scheme.onPrimary, size: 22),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

const _maxLength = 1500; // keeps the mail link short enough for every mail app

Future<void> showFeedbackSheet(BuildContext context) =>
    showAppSheet<void>(context, title: 'Send feedback', builder: (_) => const _FeedbackSheet());

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet();

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  final _controller = TextEditingController();
  String? _note;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _text => _controller.text.trim();

  String get _body => '$_text\n\n--\nSent from Mucki Mädels\n${platform.deviceInfo}';

  static const _subject = 'Mucki Mädels feedback';

  /// The phone's own mail app (whichever one is set as default).
  Future<void> _mailApp() async {
    final q = 'subject=${Uri.encodeComponent(_subject)}&body=${Uri.encodeComponent(_body)}';
    await platform.openUrl('mailto:${feedbackAddress()}?$q');
    if (mounted) setState(() => _note = 'If no mail app opened, use one of the other two buttons.');
  }

  Future<void> _gmail() async {
    final q =
        'view=cm&to=${Uri.encodeComponent(feedbackAddress())}'
        '&su=${Uri.encodeComponent(_subject)}&body=${Uri.encodeComponent(_body)}';
    await platform.openUrl('https://mail.google.com/mail/?$q');
  }

  Future<void> _copy() async {
    final ok = await platform.copyText('To: ${feedbackAddress()}\nSubject: $_subject\n\n$_body');
    if (mounted) {
      setState(() => _note = ok ? 'Copied. Paste it into any email app.' : "Your browser didn't allow copying.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final empty = _text.isEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tell me what works, what does not, or what you would like. Sending opens your email app with your '
          'message already in it. Nothing is sent until you press send there. I add your browser and device '
          'name to the end so I can reproduce problems.',
          style: helperStyle(context),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          autofocus: true,
          minLines: 4,
          maxLines: 8,
          maxLength: _maxLength,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() => _note = null),
          decoration: const InputDecoration(labelText: 'Your feedback'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: empty ? null : _mailApp,
          icon: const Icon(Icons.mail_outline),
          label: const Text('Send with my email app'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(onPressed: empty ? null : _gmail, child: const Text('Gmail in browser')),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(onPressed: empty ? null : _copy, child: const Text('Copy message')),
            ),
          ],
        ),
        if (_note != null) ...[const SizedBox(height: 8), Text(_note!, style: helperStyle(context))],
      ],
    );
  }
}
