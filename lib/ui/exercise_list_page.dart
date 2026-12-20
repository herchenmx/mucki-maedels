import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/exercise.dart';
import '../domain/weights.dart';
import 'centered_body.dart';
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
    return oneRm == null ? null : Text('1RM ${formatKg(oneRm)} kg');
  }

  TextStyle? get _nameStyle =>
      Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);

  /// An exercise name at the top level: used for exercises without variants and
  /// for the family name above its variants, so both look identical.
  Widget _nameRow(String name, String subtitle, {Exercise? tapTarget}) {
    return ListTile(
      title: Text(name, style: _nameStyle),
      subtitle: Text(subtitle),
      trailing: tapTarget == null ? null : _oneRmLabel(tapTarget),
      onTap: tapTarget == null ? null : () => _open(tapTarget),
    );
  }

  /// A variant, indented under its family name and visibly smaller than it.
  Widget _variantRow(Exercise e) {
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 40, right: 16),
      dense: true,
      title: Text(e.variantLabel),
      trailing: _oneRmLabel(e),
      onTap: () => _open(e),
    );
  }

  /// A group heading ("My exercises"): bigger than any exercise name below it.
  Widget _groupHeader(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
        child: Text(text, style: sectionTitleStyle(context)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mucki Mädels 💪')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createCustom,
        icon: const Icon(Icons.add),
        label: const Text('Custom exercise'),
      ),
      body: CenteredBody(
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
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: 'Search exercises',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                if (custom.isNotEmpty) ...[
                  _groupHeader('My exercises'),
                  for (final e in custom) ...[
                    const Divider(height: 1),
                    _nameRow(e.name, '${e.equipment.label} · ${e.muscle.label}', tapTarget: e),
                  ],
                  if (families.isNotEmpty) _groupHeader('Built-in exercises'),
                ],
                for (final entry in families.entries) ...[
                  const Divider(height: 1),
                  if (entry.value.length == 1)
                    _nameRow(
                      entry.value.single.name,
                      '${entry.value.single.equipment.label} · ${entry.value.single.muscle.label}',
                      tapTarget: entry.value.single,
                    )
                  else ...[
                    _nameRow(entry.key, entry.value.first.muscle.label),
                    for (final e in entry.value) _variantRow(e),
                  ],
                ],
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
    );
  }
}
