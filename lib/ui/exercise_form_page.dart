import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/equipment.dart';
import '../domain/exercise.dart';
import '../domain/muscle_group.dart';
import '../domain/weights.dart';
import 'centered_body.dart';
import 'kg_field.dart';
import 'round_back_button.dart';

/// Create or edit a custom exercise. Pops the saved [Exercise].
class ExerciseFormPage extends StatefulWidget {
  const ExerciseFormPage({super.key, required this.store, this.existing});

  final AppStore store;
  final Exercise? existing;

  @override
  State<ExerciseFormPage> createState() => _ExerciseFormPageState();
}

class _ExerciseFormPageState extends State<ExerciseFormPage> {
  late final TextEditingController _name;
  late final TextEditingController _base;
  late Equipment _equipment;
  MuscleGroup? _muscle;
  bool _baseTouched = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _equipment = e?.equipment ?? Equipment.machine;
    _muscle = e?.muscle;
    _base = TextEditingController(text: formatKg(e?.defaultBaseKg ?? _equipment.defaultBaseKg));
    _baseTouched = e != null;
  }

  @override
  void dispose() {
    _name.dispose();
    _base.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final muscle = _muscle;
    final base = _equipment.hasBase ? parseKg(_base.text) : 0.0;
    String? error;
    if (name.isEmpty) {
      error = 'Give the exercise a name.';
    } else if (muscle == null) {
      error = 'Pick the main muscle group.';
    } else if (base == null || base < 0 || base > 500) {
      error = 'Enter the base weight between 0 and 500 kg (0 if there is none).';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final draft = Exercise(
      id: widget.existing?.id ?? '',
      name: name,
      equipment: _equipment,
      muscle: muscle!,
      baseKg: base,
      isCustom: true,
    );
    final saved = widget.existing == null
        ? await widget.store.addCustom(draft)
        : await _update(draft);
    if (mounted) Navigator.of(context).pop(saved);
  }

  Future<Exercise> _update(Exercise draft) async {
    await widget.store.updateCustom(draft);
    return draft;
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(toolbarHeight: 72, leadingWidth: 72, leading: const RoundBackButton()),
      body: CenteredBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
              child: Text(
                editing ? 'Edit exercise' : 'Custom exercise',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(height: 1.05),
              ),
            ),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Equipment>(
              initialValue: _equipment,
              decoration: const InputDecoration(labelText: 'Equipment'),
              items: [
                for (final e in Equipment.values) DropdownMenuItem(value: e, child: Text(e.label)),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _equipment = v;
                  if (!_baseTouched) _base.text = formatKg(v.defaultBaseKg);
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<MuscleGroup>(
              initialValue: _muscle,
              decoration: const InputDecoration(labelText: 'Main muscle group'),
              items: [
                for (final m in MuscleGroup.values)
                  DropdownMenuItem(value: m, child: Text('${m.label} · ${m.size.name}')),
              ],
              onChanged: (v) => setState(() => _muscle = v),
            ),
            if (_equipment.hasBase) ...[
              const SizedBox(height: 16),
              KgField(
                controller: _base,
                label: 'Base weight',
                onChanged: (_) => _baseTouched = true,
              ),
              const SizedBox(height: 4),
              Text(
                'What is always on before you add plates: the empty bar, the carriage, a sled. '
                'Use 0 if there is none. You can change it per exercise later.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: Text(editing ? 'Save' : 'Create exercise')),
          ],
        ),
      ),
    );
  }
}
