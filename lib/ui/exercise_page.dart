import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../domain/equipment.dart';
import '../domain/exercise.dart';
import '../domain/exercise_settings.dart';
import '../domain/load_description.dart';
import '../domain/plates.dart';
import '../domain/strength_level.dart';
import '../domain/training_mode.dart';
import '../domain/warmup.dart';
import '../domain/weights.dart';
import 'base_dialog.dart';
import 'bodyweight_dialog.dart';
import 'centered_body.dart';
import 'exercise_form_page.dart';
import 'max_sheet.dart';
import 'section_card.dart';

class ExercisePage extends StatelessWidget {
  const ExercisePage({super.key, required this.store, required this.exerciseId});

  final AppStore store;
  final String exerciseId;

  Exercise? _find() {
    for (final e in store.allExercises) {
      if (e.id == exerciseId) return e;
    }
    return null;
  }

  Future<void> _editMax(BuildContext context, Exercise ex, ExerciseSettings s) async {
    final updated = await showMaxSheet(
      context,
      current: s,
      perDumbbell: ex.equipment == Equipment.dumbbell,
    );
    if (updated != null) await store.saveSettings(ex.id, updated);
  }

  Future<void> _editBase(BuildContext context, Exercise ex, ExerciseSettings s, double base) async {
    final updated = await showBaseDialog(
      context,
      title: 'Base weight',
      current: base,
      options: ex.quickBaseOptions,
    );
    if (updated != null) await store.saveSettings(ex.id, s.withBase(updated));
  }

  Future<void> _editBodyweight(BuildContext context) async {
    final bw = await showBodyweightDialog(context, current: store.bodyweightKg);
    if (bw != null) await store.setBodyweight(bw);
  }

  Future<void> _edit(BuildContext context, Exercise ex) async {
    await Navigator.of(context).push<Exercise>(
      MaterialPageRoute<Exercise>(builder: (_) => ExerciseFormPage(store: store, existing: ex)),
    );
  }

  Future<void> _delete(BuildContext context, Exercise ex) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete exercise?'),
        content: Text('"${ex.name}" and its saved max will be removed from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await store.deleteCustom(ex.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final ex = _find();
        if (ex == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: Text('Exercise not found.')));
        }
        final s = store.settingsFor(ex.id);
        final base = ex.equipment.hasBase ? (s.baseKg ?? ex.defaultBaseKg) : 0.0;
        final mode = store.mode;
        final oneRm = s.oneRmKg;
        final plateSet = ex.equipment.usesPlates ? store.plateSet : null;
        final working = oneRm == null
            ? null
            : workingWeightKg(
                oneRmKg: oneRm,
                mode: mode,
                equipment: ex.equipment,
                baseKg: base,
                plateSet: plateSet,
              );
        final warmups = working == null
            ? const <WarmupSet>[]
            : suggestWarmups(
                muscle: ex.muscle,
                equipment: ex.equipment,
                workingKg: working,
                baseKg: base,
                plateSet: plateSet,
              );

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 72,
            leadingWidth: 72,
            leading: Padding(
              padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.secondary,
                  foregroundColor: Theme.of(context).colorScheme.onSecondary,
                ),
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            actions: [
              if (ex.isCustom)
                PopupMenuButton<String>(
                  onSelected: (v) => v == 'edit' ? _edit(context, ex) : _delete(context, ex),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
          body: CenteredBody(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                  child: Text(
                    ex.name,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(height: 1.05),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text(ex.equipment.label)),
                    Chip(label: Text('${ex.muscle.label} · ${ex.muscle.size.name}')),
                  ],
                ),
                const SizedBox(height: 12),
                _MaxCard(
                  settings: s,
                  perDumbbell: ex.equipment == Equipment.dumbbell,
                  onEdit: () => _editMax(context, ex, s),
                ),
                const SizedBox(height: 12),
                _ModeCard(store: store, mode: mode),
                if (ex.equipment.hasBase) ...[
                  const SizedBox(height: 12),
                  _BaseCard(
                    equipment: ex.equipment,
                    baseKg: base,
                    onEdit: () => _editBase(context, ex, s, base),
                  ),
                ],
                if (plateSet != null) ...[
                  const SizedBox(height: 12),
                  _PlatesCard(selected: store.plates, onChanged: store.setPlates),
                ],
                if (working != null) ...[
                  const SizedBox(height: 12),
                  _WorkingHero(exercise: ex, mode: mode, workingKg: working, baseKg: base, plateSet: plateSet),
                  const SizedBox(height: 12),
                  _WarmupCard(
                    exercise: ex,
                    warmups: warmups,
                    baseKg: base,
                    workingKg: working,
                    mode: mode,
                    plateSet: plateSet,
                  ),
                ],
                const SizedBox(height: 12),
                _StrengthCard(
                  exercise: ex,
                  oneRmKg: oneRm,
                  baseKg: base,
                  bodyweightKg: store.bodyweightKg,
                  onEditBodyweight: () => _editBodyweight(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Plates for one side as text ("20 kg + 1 kg"), or null when not plate-loaded.
String? _platesText(PlateSet? plateSet, double totalKg, double baseKg) {
  if (plateSet == null) return null;
  final plates = plateSet.fewest(_perSide(totalKg, baseKg));
  return plates == null || plates.isEmpty ? null : formatPlates(plates);
}

double _perSide(double totalKg, double baseKg) => ((totalKg - baseKg) / 2).clamp(0.0, double.infinity);

class _MaxCard extends StatelessWidget {
  const _MaxCard({required this.settings, required this.perDumbbell, required this.onEdit});

  final ExerciseSettings settings;
  final bool perDumbbell;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final oneRm = settings.oneRmKg;
    final unit = perDumbbell ? 'kg per dumbbell' : 'kg';
    return SectionCard(
      title: 'Your max',
      trailing: oneRm == null ? null : EditButton(onPressed: onEdit),
      children: [
        if (oneRm == null) ...[
          const Text('Tell me your 1RM or your last heavy set and I will work out the rest.'),
          const SizedBox(height: 12),
          FilledButton(onPressed: onEdit, child: const Text('Set your max')),
        ] else ...[
          Text('${formatKg(oneRm)} $unit', style: emphasisStyle(context)),
          Text(
            settings.isEstimated
                ? 'Estimated 1RM from ${formatKg(settings.heavyWeightKg!)} kg × ${settings.heavyReps}'
                : '1RM',
            style: helperStyle(context),
          ),
        ],
      ],
    );
  }
}

class _StrengthCard extends StatelessWidget {
  const _StrengthCard({
    required this.exercise,
    required this.oneRmKg,
    required this.baseKg,
    required this.bodyweightKg,
    required this.onEditBodyweight,
  });

  final Exercise exercise;
  final double? oneRmKg;
  final double baseKg;
  final double? bodyweightKg;
  final VoidCallback onEditBodyweight;

  @override
  Widget build(BuildContext context) {
    final bw = bodyweightKg;
    final perDumbbell = exercise.equipment == Equipment.dumbbell;
    // Dumbbells: levels compare the pair, so work in totals and show per dumbbell.
    final factor = perDumbbell ? 2.0 : 1.0;
    String kg(double total) => '${formatKg(total / factor)} kg${perDumbbell ? ' each' : ''}';

    final List<Widget> children;
    if (oneRmKg == null) {
      children = const [Text('Set your max first.')];
    } else if (bw == null) {
      children = [
        const Text('Enter your bodyweight to see where your max sits.'),
        const SizedBox(height: 12),
        FilledButton(onPressed: onEditBodyweight, child: const Text('Set bodyweight')),
      ];
    } else {
      final thresholds = levelThresholdsKg(
        size: exercise.muscle.size,
        bodyweightKg: bw,
        equipment: exercise.equipment,
        baseKg: baseKg,
      );
      final r = classifyStrength(oneRmKg: oneRmKg! * factor, thresholdsKg: thresholds);
      final String headline;
      final String detail;
      if (r.level == null) {
        headline = 'Below beginner';
        detail = 'Beginner starts at ${kg(r.beginnerThresholdKg)} (1RM).';
      } else if (r.next == null) {
        headline = r.level!.label;
        detail = 'Top level reached.';
      } else {
        headline = r.level!.label;
        detail = '${(r.progress * 100).floor()}% of the way to ${r.next!.label} '
            '(needs ${kg(r.nextThresholdKg!)} 1RM).';
      }
      children = [
        Text(headline, style: emphasisStyle(context)),
        if (r.next != null) ...[
          const SizedBox(height: 8),
          LinearProgressIndicator(value: r.progress),
        ],
        const SizedBox(height: 8),
        Text(detail),
        Text('Based on ${formatKg(bw)} kg bodyweight. Approximate.', style: helperStyle(context)),
      ];
    }

    return SectionCard(
      title: 'Strength level',
      trailing: oneRmKg != null && bw != null ? EditButton(onPressed: onEditBodyweight, label: 'Bodyweight') : null,
      children: children,
    );
  }
}

class _BaseCard extends StatelessWidget {
  const _BaseCard({required this.equipment, required this.baseKg, required this.onEdit});

  final Equipment equipment;
  final double baseKg;
  final VoidCallback onEdit;

  String get _what => switch (equipment) {
        Equipment.barbell => 'The empty bar',
        Equipment.smith => 'The Smith carriage',
        Equipment.plateLoaded => 'The sled or carriage',
        _ => "The machine's starting weight",
      };

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Base weight',
      trailing: EditButton(onPressed: onEdit),
      children: [
        Text('${formatKg(baseKg)} kg', style: emphasisStyle(context)),
        Text('$_what, before any plates. Your max includes it.', style: helperStyle(context)),
      ],
    );
  }
}

class _PlatesCard extends StatelessWidget {
  const _PlatesCard({required this.selected, required this.onChanged});

  final List<double> selected;
  final ValueChanged<List<double>> onChanged;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Available plates',
      children: [
        Text(
          'Tap the sizes you have. The same plates are used for every barbell, Smith and '
          'plate-loaded exercise, one of each on each side.',
          style: helperStyle(context),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final p in plateSizesKg)
              FilterChip(
                label: Text('${formatKg(p)} kg'),
                selected: selected.contains(p),
                onSelected: (on) => onChanged(on ? [...selected, p] : selected.where((e) => e != p).toList()),
              ),
          ],
        ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.store, required this.mode});

  final AppStore store;
  final TrainingMode mode;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Training mode',
      children: [
        Text(mode.name, style: emphasisStyle(context)),
        Slider(
          value: store.modeIndex.toDouble(),
          min: 0,
          max: (trainingModes.length - 1).toDouble(),
          divisions: trainingModes.length - 1,
          label: mode.name,
          semanticFormatterCallback: (v) => trainingModes[v.round()].name,
          onChanged: (v) => store.setMode(v.round()),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Heaviest', style: helperStyle(context)),
            Text('Lightest', style: helperStyle(context)),
          ],
        ),
        const SizedBox(height: 8),
        Text('${mode.repsLabel} · ${mode.percentLabel} · ${mode.restLabel}'),
      ],
    );
  }
}

/// The answer: the one place that is bigger than a section header.
class _WorkingHero extends StatelessWidget {
  const _WorkingHero({
    required this.exercise,
    required this.mode,
    required this.workingKg,
    required this.baseKg,
    required this.plateSet,
  });

  final Exercise exercise;
  final TrainingMode mode;
  final double workingKg;
  final double baseKg;
  final PlateSet? plateSet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = describeLoad(
      totalKg: workingKg,
      equipment: exercise.equipment,
      baseKg: baseKg,
      platesText: _platesText(plateSet, workingKg, baseKg),
    );
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${formatKg(workingKg)} kg',
              style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const Text('Working weight'),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(detail),
            ],
            const SizedBox(height: 8),
            Text(
              '${mode.repsLabel} · ${mode.restLabel}',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _WarmupCard extends StatelessWidget {
  const _WarmupCard({
    required this.exercise,
    required this.warmups,
    required this.baseKg,
    required this.workingKg,
    required this.mode,
    required this.plateSet,
  });

  final Exercise exercise;
  final List<WarmupSet> warmups;
  final double baseKg;
  final double workingKg;
  final TrainingMode mode;
  final PlateSet? plateSet;

  @override
  Widget build(BuildContext context) {
    final plateSet = this.plateSet;

    // One row per warmup set; plate-loaded equipment also gets the working sets
    // as the last row so the final jump is explained too.
    final rows = <_SetRow>[
      for (var i = 0; i < warmups.length; i++)
        _SetRow(
          number: i + 1,
          title: '${formatKg(warmups[i].weightKg)} kg × ${warmups[i].reps} reps',
          totalKg: warmups[i].weightKg,
        ),
      if (warmups.isNotEmpty && plateSet != null)
        _SetRow(
          number: null,
          title: 'Working sets · ${formatKg(workingKg)} kg × ${mode.repsLabel}',
          totalKg: workingKg,
        ),
    ];

    return SectionCard(
      title: 'Warmup sets',
      children: [
        Text(
          plateSet == null
              ? 'Each numbered circle is one set: weight × reps.'
              : 'Each numbered circle is one set: weight × reps. '
                  'Below it, what to change on the bar compared to the set before.',
          style: helperStyle(context),
        ),
        const SizedBox(height: 8),
        if (warmups.isEmpty)
          Text(exercise.muscle.skipsWarmup
              ? 'No warmups for ${exercise.muscle.label.toLowerCase()}.'
              : 'Light enough to go straight into your working sets.')
        else
          for (var i = 0; i < rows.length; i++) _row(context, rows, i),
      ],
    );
  }

  Widget _row(BuildContext context, List<_SetRow> rows, int i) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final row = rows[i];
    final plateSet = this.plateSet;
    final load = describeLoad(
      totalKg: row.totalKg,
      equipment: exercise.equipment,
      baseKg: baseKg,
      platesText: _platesText(plateSet, row.totalKg, baseKg),
    );

    // The very first set starts from the empty bar, so there is nothing to change.
    Widget? change;
    if (plateSet != null && i > 0) {
      final prev = rows[i - 1];
      final prevLabel = prev.number == null ? 'the set before' : 'set ${prev.number}';
      final prevSide = _perSide(prev.totalKg, baseKg);
      final c = describePlateChange(
        fromPerSideKg: prevSide,
        toPerSideKg: _perSide(row.totalKg, baseKg),
        plates: plateSet,
      );
      change = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          Text('From $prevLabel (${formatKg(prevSide)} kg per side):', style: helperStyle(context)),
          Text(c.headline, style: emphasisStyle(context)),
          for (final alt in c.alternatives) Text(alt, style: helperStyle(context)),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: row.number == null ? scheme.primary : null,
            foregroundColor: row.number == null ? scheme.onPrimary : null,
            child: row.number == null
                ? const Icon(Icons.fitness_center, size: 16)
                : Text('${row.number}'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.title, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                if (load.isNotEmpty) Text(load, style: helperStyle(context)),
                ?change,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SetRow {
  const _SetRow({required this.number, required this.title, required this.totalKg});

  /// Null for the working sets.
  final int? number;
  final String title;
  final double totalKg;
}
