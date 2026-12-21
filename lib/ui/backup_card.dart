import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/backup.dart';
import '../platform/platform.dart';
import 'app_sheet.dart';
import 'section_card.dart';

/// "5 days ago (18 Dec)"
String describeBackupAge(DateTime? last, DateTime now) {
  if (last == null) return 'never';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final days = DateTime(now.year, now.month, now.day).difference(DateTime(last.year, last.month, last.day)).inDays;
  final ago = days <= 0 ? 'today' : (days == 1 ? 'yesterday' : '$days days ago');
  return '$ago (${last.day} ${months[last.month - 1]})';
}

/// Runs a whole export. Only a backup that went all the way through counts as made.
Future<void> runExport(BuildContext context, AppStore store) async {
  final messenger = ScaffoldMessenger.of(context);
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final name = 'mucki-maedels-backup-${now.year}-${two(now.month)}-${two(now.day)}.json';
  final outcome = await platform.saveBackup(name, store.exportJson());
  switch (outcome) {
    case SaveOutcome.saved:
      await store.markExported();
      messenger.showSnackBar(const SnackBar(content: Text('Backup saved. Keep that file safe.')));
    case SaveOutcome.cancelled:
      messenger.showSnackBar(const SnackBar(content: Text('Export cancelled, so no backup was made.')));
    case SaveOutcome.unconfirmed:
      // A plain download: the browser cannot tell us whether the file was kept.
      if (!context.mounted) return;
      final ok = await showAppSheet<bool>(
        context,
        title: 'Did the file save?',
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your browser started downloading $name. Check your downloads and confirm only if the file is '
              'really there. Only then does it count as a backup.',
              style: helperStyle(ctx),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text("Yes, it's saved")),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('No, or not sure')),
          ],
        ),
      );
      if (ok == true) {
        await store.markExported();
        messenger.showSnackBar(const SnackBar(content: Text('Backup saved. Keep that file safe.')));
      } else {
        messenger.showSnackBar(const SnackBar(content: Text('No backup counted. Try the export again.')));
      }
  }
}

/// Picks a backup file and, after asking, replaces the app's data with it.
Future<void> runImport(BuildContext context, AppStore store) async {
  final messenger = ScaffoldMessenger.of(context);
  final text = await platform.pickBackup();
  if (text == null) return;
  final Backup backup;
  try {
    backup = Backup.parse(text);
  } on BackupFormatException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return;
  }
  if (!context.mounted) return;
  final withMax = backup.settings.values.where((s) => s.oneRmKg != null).length;
  final ok = await showAppSheet<bool>(
    context,
    title: 'Replace your data?',
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'This backup has $withMax exercise${withMax == 1 ? '' : 's'} with a max and '
          '${backup.customExercises.length} custom exercise${backup.customExercises.length == 1 ? '' : 's'}. '
          'Importing replaces everything that is in the app right now.',
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Replace my data'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
      ],
    ),
  );
  if (ok != true) return;
  await store.restore(backup);
  messenger.showSnackBar(const SnackBar(content: Text('Backup imported.')));
}

/// The note at the top of the start page: where the data lives, the export / import
/// buttons, when the last backup went through, and the reminder choices.
class BackupCard extends StatefulWidget {
  const BackupCard({super.key, required this.store});

  final AppStore store;

  @override
  State<BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<BackupCard> {
  bool? _persisted;
  String? _notifyHint;

  @override
  void initState() {
    super.initState();
    platform.requestPersistence().then((v) {
      if (mounted) setState(() => _persisted = v);
    });
  }

  Future<void> _toggleNotify(bool on) async {
    final store = widget.store;
    if (!on) {
      setState(() => _notifyHint = null);
      return store.setReminders(notify: false);
    }
    final permission = platform.notificationPermission == 'granted'
        ? 'granted'
        : await platform.requestNotificationPermission();
    if (!mounted) return;
    if (permission == 'granted') {
      setState(() => _notifyHint = null);
      await store.setReminders(notify: true);
    } else {
      setState(
        () => _notifyHint = permission == 'unsupported'
            ? "This browser can't show notifications here. The in-app reminder works everywhere."
            : 'Notifications are blocked or were not allowed. You can allow them in your browser settings.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final due = store.backupDue;
    final bold = TextStyle(fontWeight: FontWeight.w700, color: scheme.onSurface);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: SectionCard(
        title: 'Your data is yours',
        isError: due,
        children: [
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'This app does not use databases. Your data is yours: nothing leaves your device. ',
                ),
                const TextSpan(text: 'This means '),
                TextSpan(text: 'you need to regularly export your data to back it up', style: bold),
                const TextSpan(
                  text:
                      '. If you like, we can send you notification reminders and/or display reminders, '
                      'which we would send every 7 days.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            due
                ? 'Last backup: ${describeBackupAge(store.lastExport, now)}. Time for a new one!'
                : 'Last backup: ${describeBackupAge(store.lastExport, now)}',
            style: emphasisStyle(context),
          ),
          if (_persisted != null)
            Text(
              _persisted!
                  ? 'Your browser has promised to keep this data and not delete it on its own.'
                  : 'Your browser has not promised to keep this data. It may delete it, so back it up.',
              style: helperStyle(context),
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => runExport(context, store),
                icon: const Icon(Icons.file_upload_outlined),
                label: const Text('Export backup'),
              ),
              OutlinedButton.icon(
                onPressed: () => runImport(context, store),
                icon: const Icon(Icons.file_download_outlined),
                label: const Text('Import backup'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: store.remindInApp,
            onChanged: (v) => store.setReminders(inApp: v ?? false),
            title: const Text('Remind me in the app every 7 days'),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: store.remindNotify,
            onChanged: (v) => _toggleNotify(v ?? false),
            title: const Text('Send me a notification every 7 days'),
            subtitle: Text(
              _notifyHint ??
                  'Needs your permission. There is no server, so this works when the app is installed to your '
                      'home screen and your browser allows background reminders; otherwise it shows when you open the app.',
              style: helperStyle(context),
            ),
          ),
        ],
      ),
    );
  }
}
