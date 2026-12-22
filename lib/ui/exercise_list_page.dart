import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/exercise.dart';
import '../domain/weights.dart';
import '../platform/platform.dart';
import 'backup_card.dart';
import 'centered_body.dart';
import 'app_sheet.dart';
import 'exercise_form_page.dart';
import 'exercise_page.dart';
import 'section_card.dart';

class ExerciseListPage extends StatefulWidget {
  const ExerciseListPage({super.key, required this.store});

  final AppStore store;

  @override
  State<ExerciseListPage> createState() => _ExerciseListPageState();
}

class _ExerciseListPageState extends State<ExerciseListPage> {
  String _query = '';

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_syncReminders);
    platform.onAppVisible(_remind);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncReminders();
      _remind();
    });
  }

  @override
  void dispose() {
    widget.store.removeListener(_syncReminders);
    super.dispose();
  }

  /// Tells the service worker how reminders are set, so it can remind while the app is closed.
  void _syncReminders() {
    final s = widget.store;
    platform.syncReminderState(
      enabled: s.remindNotify,
      lastExport: s.lastExport,
      baseline: s.reminderBaseline,
      lastNotified: s.lastNotified,
    );
  }

  bool _toastShown = false;

  /// A backup is due: show the in-app toast (once per start) and the notification
  /// (at most once a day), whichever the user switched on.
  Future<void> _remind() async {
    final s = widget.store;
    if (!mounted || !s.backupDue) return;
    if (s.remindInApp && !_toastShown) {
      _toastShown = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Time to back up your data.'),
          duration: const Duration(seconds: 12),
          action: SnackBarAction(label: 'Export now', onPressed: () => runExport(context, s)),
        ),
      );
    }
    final last = s.lastNotified;
    if (s.remindNotify &&
        platform.notificationPermission == 'granted' &&
        (last == null || DateTime.now().difference(last) >= const Duration(hours: 20))) {
      if (await platform.notify(
        'Time to back up your data',
        'Your Mucki Mädels data only lives on this device. Open the app and tap Export.',
      )) {
        await s.markNotified();
      }
    }
  }

  bool _matches(Exercise e) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return e.name.toLowerCase().contains(q) ||
        e.muscle.label.toLowerCase().contains(q) ||
        e.equipment.label.toLowerCase().contains(q);
  }

  void _open(Exercise e) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ExercisePage(store: widget.store, exerciseId: e.id)),
    );
  }

  Future<void> _createCustom() async {
    final created = await Navigator.of(context).push<Exercise>(
      MaterialPageRoute<Exercise>(builder: (_) => ExerciseFormPage(store: widget.store)),
    );
    if (created != null && mounted) _open(created);
  }

  Widget? _oneRmLabel(Exercise e) {
    final oneRm = widget.store.settingsFor(e.id).oneRmKg;
    if (oneRm == null) return null;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(20)),
      child: Text(
        '1RM ${formatKg(oneRm)} kg',
        style: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }

  TextStyle? get _nameStyle =>
      Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);

  /// Arch-shaped badge (the app's signature shape) holding a dumbbell.
  Widget _badge() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 52,
      decoration: BoxDecoration(
        color: scheme.secondary,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
          bottomLeft: Radius.circular(10),
          bottomRight: Radius.circular(10),
        ),
      ),
      child: Icon(Icons.fitness_center, color: scheme.primary, size: 22),
    );
  }

  /// An exercise name at the top level: used for exercises without variants and
  /// for families with variants, so both look identical.
  Widget _nameRow(String name, String subtitle, {required VoidCallback onTap, Widget? trailing}) {
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      leading: _badge(),
      title: Text(name, style: _nameStyle),
      subtitle: Text(subtitle),
      trailing: trailing,
      onTap: onTap,
    );
  }

  Widget _exerciseRow(Exercise e) => _nameRow(
        e.name,
        '${e.equipment.label} · ${e.muscle.label}',
        onTap: () => _open(e),
        trailing: _oneRmLabel(e),
      );

  /// Lets the user pick which variant of [family] they mean.
  Future<void> _pickVariant(String family, List<Exercise> variants) async {
    final picked = await showAppSheet<Exercise>(
      context,
      title: family,
      builder: (ctx) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in variants)
            ChoiceChip(
              label: Text(_variantChipLabel(e)),
              selected: false,
              onSelected: (_) => Navigator.of(ctx).pop(e),
            ),
        ],
      ),
    );
    if (picked != null && mounted) _open(picked);
  }

  String _variantChipLabel(Exercise e) {
    final oneRm = widget.store.settingsFor(e.id).oneRmKg;
    return oneRm == null ? e.variantLabel : '${e.variantLabel} · 1RM ${formatKg(oneRm)} kg';
  }

  /// A group heading ("My exercises"): bigger than any exercise name below it.
  Widget _groupHeader(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
        child: Text(text, style: sectionTitleStyle(context)),
      );

  Widget _card(List<Widget> rows) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Column(children: rows),
        ),
      );

  Widget _header() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          Text(
            'Mucki Mädels',
            style: theme.textTheme.displayMedium?.copyWith(height: 1.0),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createCustom,
        icon: const Icon(Icons.add),
        label: const Text('Custom exercise'),
      ),
      body: SafeArea(
        child: CenteredBody(
          child: ListenableBuilder(
            listenable: widget.store,
            builder: (context, _) {
              final all = widget.store.allExercises.where(_matches).toList();
              final custom = all.where((e) => e.isCustom).toList();
              final families = <String, List<Exercise>>{};
              for (final e in all.where((e) => !e.isCustom)) {
                (families[e.family ?? e.name] ??= []).add(e);
              }
              return ListView(
                padding: const EdgeInsets.only(bottom: 110),
                children: [
                  _header(),
                  BackupCard(store: widget.store),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        hintText: 'Search exercises',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  if (custom.isNotEmpty) ...[
                    _groupHeader('My exercises'),
                    for (final e in custom)
                      _card([_exerciseRow(e)]),
                    if (families.isNotEmpty) _groupHeader('Built-in exercises'),
                  ],
                  for (final entry in families.entries)
                    if (entry.value.length == 1)
                      _card([_exerciseRow(entry.value.single)])
                    else
                      _card([
                        _nameRow(
                          entry.key,
                          '${entry.value.first.muscle.label} · ${entry.value.length} variants',
                          onTap: () => _pickVariant(entry.key, entry.value),
                          trailing: const Icon(Icons.chevron_right),
                        ),
                      ]),
                  if (all.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('No exercise found. Create your own with the button below.')),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
