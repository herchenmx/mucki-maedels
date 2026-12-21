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
import 'app_sheet.dart';
import 'base_sheet.dart';
import 'bodyweight_sheet.dart';
import 'centered_body.dart';
import 'exercise_form_page.dart';
import 'level_guess_sheet.dart';
import 'max_sheet.dart';
import 'round_back_button.dart';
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

  /// "I don't know": estimate the max from bodyweight and the level the user picks.
  Future<void> _guessMax(BuildContext context, Exercise ex, ExerciseSettings s, double? base) async {
    final guess = await showLevelGuessSheet(
      context,
      exercise: ex,
      baseKg: base,
      bodyweightKg: store.bodyweightKg,
      initialLevel: s.levelGuess,
    );
    if (guess == null) return;
    await store.setBodyweight(guess.bodyweightKg);
    await store.saveSettings(ex.id, s.withLevelGuess(guess.oneRmKg, guess.level));
  }

  Future<void> _editBase(BuildContext context, Exercise ex, ExerciseSettings s, double? base) async {
    final updated = await showBaseSheet(context, current: base, options: ex.quickBaseOptions);
    if (updated != null) await store.saveSettings(ex.id, s.withBase(updated));
  }

  Future<void> _editBodyweight(BuildContext context) async {
    final bw = await showBodyweightSheet(context, current: store.bodyweightKg);
    if (bw != null) await store.setBodyweight(bw);
  }

  Future<void> _edit(BuildContext context, Exercise ex) async {
    await Navigator.of(context).push<Exercise>(
      MaterialPageRoute<Exercise>(builder: (_) => ExerciseFormPage(store: store, existing: ex)),
    );
  }

  Future<void> _delete(BuildContext context, Exercise ex) async {
    final ok = await showAppSheet<bool>(
      context,
      title: 'Delete exercise?',
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('"${ex.name}" and its saved max will be removed from this device.'),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(ctx).colorScheme.error,
                    foregroundColor: Theme.of(ctx).colorScheme.onError,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Delete'),
                ),
              ),
            ],
          ),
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
        // The base weight is never assumed: null = the user has not set it yet.
        // Equipment without a base (dumbbells) needs none.
        final double? base = ex.equipment.hasBase ? (s.baseKg ?? (ex.isCustom ? ex.baseKg : null)) : 0.0;
        final mode = store.mode;
        final oneRm = s.oneRmKg;
        final plateSet = ex.equipment.usesPlates ? store.plateSet : null;
        final working = oneRm == null || base == null
            ? null
            : workingWeightKg(
                oneRmKg: oneRm,
                mode: mode,
                equipment: ex.equipment,
                baseKg: base,
                plateSet: plateSet,
              );
        final warmups = working == null || base == null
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
            leading: const RoundBackButton(),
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
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                  child: Text(
                    ex.name,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(height: 1.05),
                  ),
                ),
                _IntroCard(
                  hasMax: oneRm != null,
                  modeChosen: store.modeChosen,
                  baseSet: ex.equipment.hasBase ? base != null : null,
                  platesChosen: plateSet != null ? store.platesChosen : null,
                ),
                const SizedBox(height: 12),
                _MaxCard(
                  settings: s,
                  perDumbbell: ex.equipment == Equipment.dumbbell,
                  bodyweightKg: store.bodyweightKg,
                  onEdit: () => _editMax(context, ex, s),
                  onGuess: () => _guessMax(context, ex, s, base),
                ),
                const SizedBox(height: 12),
                _ModeCard(store: store, mode: mode),
                if (ex.equipment.hasBase) ...[
                  const SizedBox(height: 12),
                  _BaseCard(baseKg: base, onEdit: () => _editBase(context, ex, s, base)),
                ],
                if (plateSet != null) ...[
                  const SizedBox(height: 12),
                  _PlatesCard(
                    selected: store.plates,
                    chosen: store.platesChosen,
                    onChanged: store.setPlates,
                  ),
                ],
                if (base == null) ...[
                  const SizedBox(height: 12),
                  _BlockedCard(onSetBase: () => _editBase(context, ex, s, base)),
                ] else if (working != null) ...[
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
                  levelGuess: s.levelGuess,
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

/// Explains what the page needs and ticks each item off as the user fills it in.
/// Items that do not apply to this equipment (no base, no plates) are left out.
class _IntroCard extends StatelessWidget {
  const _IntroCard({
    required this.hasMax,
    required this.modeChosen,
    required this.baseSet,
    required this.platesChosen,
  });

  final bool hasMax;
  final bool modeChosen;

  /// Null = this equipment has no base weight.
  final bool? baseSet;

  /// Null = this equipment does not use plates.
  final bool? platesChosen;

  @override
  Widget build(BuildContext context) {
    final emphasis = TextStyle(fontStyle: FontStyle.italic, fontWeight: FontWeight.w700);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "To give you guidance on the number of warmup sets and how to do weight progression that's "
              'fully tailored to you, and to save you all that plates math, we need the following information:',
            ),
            const SizedBox(height: 14),
            _ChecklistItem(
              done: hasMax,
              lead: 'Your 1 rep max',
              rest: [
                const TextSpan(text: " (or the heaviest you've shifted) for "),
                TextSpan(text: 'this exercise', style: emphasis),
                const TextSpan(text: ". Don't worry if you don't know, we can guide you through this too."),
              ],
            ),
            _ChecklistItem(
              done: modeChosen,
              lead: 'Your training mode',
              rest: const [
                TextSpan(
                  text: ': this influences the structure of your exercise (number of warmup sets, how the weight '
                      'progresses per warmup set, how many reps for each warmup and normal set, how many normal '
                      'sets, and how much rest you should give your body between sets).',
                ),
              ],
            ),
            if (baseSet != null)
              _ChecklistItem(
                done: baseSet!,
                lead: "Your equipment's base weight",
                rest: const [
                  TextSpan(
                    text: ': virtually all equipment comes with some base resistance that you lift along with '
                        "everything else. This should be factored in! Don't cheat yourself out of counting it.",
                  ),
                ],
              ),
            if (platesChosen != null)
              _ChecklistItem(
                done: platesChosen!,
                lead: 'Your available plates',
                rest: const [
                  TextSpan(
                    text: ': this is where we save you all the plates magic and tell you exactly what to put on '
                        'your equipment, so you can focus on training.',
                  ),
                ],
              ),
            const SizedBox(height: 6),
            const Text('Each section below asks for exactly this input. All numbers are stored on your device only!'),
          ],
        ),
      ),
    );
  }
}

/// One line of the checklist: a tick, plain until the input is done, accent colour after.
class _ChecklistItem extends StatelessWidget {
  const _ChecklistItem({required this.done, required this.lead, required this.rest});

  final bool done;
  final String lead;
  final List<InlineSpan> rest;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = done ? scheme.primary : scheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 10),
            child: Icon(Icons.check, size: 20, color: color),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: lead, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
                  ...rest,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MaxCard extends StatelessWidget {
  const _MaxCard({
    required this.settings,
    required this.perDumbbell,
    required this.bodyweightKg,
    required this.onEdit,
    required this.onGuess,
  });

  final ExerciseSettings settings;
  final bool perDumbbell;
  final double? bodyweightKg;
  final VoidCallback onEdit;
  final VoidCallback onGuess;

  @override
  Widget build(BuildContext context) {
    final oneRm = settings.oneRmKg;
    final unit = perDumbbell ? 'kg per dumbbell' : 'kg';
    final guess = settings.levelGuess;
    return SectionCard(
      title: 'Your max',
      trailing: oneRm == null ? null : EditButton(onPressed: onEdit),
      children: [
        if (oneRm == null) ...[
          const Text('Tell me your 1RM or your last heavy set and I will work out the rest.'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton(onPressed: onEdit, child: const Text('Set your max')),
              OutlinedButton(onPressed: onGuess, child: const Text("I don't know")),
            ],
          ),
        ] else ...[
          Text('${formatKg(oneRm)} $unit', style: emphasisStyle(context)),
          Text(
            guess != null
                ? 'Estimated from your bodyweight${bodyweightKg == null ? '' : ' (${formatKg(bodyweightKg!)} kg)'} '
                    'and your own guess: ${StrengthLevel.values[guess].label}.'
                : settings.isEstimated
                    ? 'Estimated 1RM from ${formatKg(settings.heavyWeightKg!)} kg × ${settings.heavyReps}'
                    : '1RM',
            style: helperStyle(context),
          ),
          if (guess != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: onGuess, child: const Text('Change my guess')),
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
    required this.levelGuess,
    required this.baseKg,
    required this.bodyweightKg,
    required this.onEditBodyweight,
  });

  final Exercise exercise;
  final double? oneRmKg;

  /// Set when the max is only the user's own idea of their level.
  final int? levelGuess;

  /// Null = equipment has a base that is not set yet.
  final double? baseKg;
  final double? bodyweightKg;
  final VoidCallback onEditBodyweight;

  @override
  Widget build(BuildContext context) {
    final bw = bodyweightKg;
    final base = baseKg;
    final perDumbbell = exercise.equipment == Equipment.dumbbell;
    // Dumbbells: levels compare the pair, so work in totals and show per dumbbell.
    final factor = perDumbbell ? 2.0 : 1.0;
    String kg(double total) => '${formatKg(total / factor)} kg${perDumbbell ? ' each' : ''}';

    final List<Widget> children;
    if (oneRmKg == null) {
      children = const [Text('Set your max first.')];
    } else if (levelGuess != null) {
      children = [
        Text(StrengthLevel.values[levelGuess!].label, style: emphasisStyle(context)),
        const SizedBox(height: 4),
        const Text('This is the level you picked yourself, so there is nothing to compare yet.'),
        Text('Enter your real max to see where you stand.', style: helperStyle(context)),
      ];
    } else if (base == null) {
      children = const [Text('Set your equipment base weight first.')];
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
        baseKg: base,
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
      title: 'Your strength level',
      trailing: oneRmKg != null && levelGuess == null && base != null && bw != null
          ? EditButton(onPressed: onEditBodyweight, label: 'Bodyweight')
          : null,
      children: children,
    );
  }
}

/// The base weight is never assumed. Until it is set this card is an error and
/// the working weight and warmups below are blocked.
class _BaseCard extends StatelessWidget {
  const _BaseCard({required this.baseKg, required this.onEdit});

  final double? baseKg;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = baseKg;
    if (base == null) {
      return SectionCard(
        title: 'Your equipment base weight',
        isError: true,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: scheme.error),
              const SizedBox(width: 8),
              Text(
                'Required: not set yet',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onErrorContainer,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'What does your equipment weigh before any plates go on? Your max includes it, and the '
            'plates maths cannot work without it.',
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
            onPressed: onEdit,
            child: const Text('Set base weight'),
          ),
        ],
      );
    }
    return SectionCard(
      title: 'Your equipment base weight',
      trailing: EditButton(onPressed: onEdit),
      children: [
        Text('${formatKg(base)} kg', style: emphasisStyle(context)),
        Text(
          'What your equipment weighs before any plates go on. Your max includes it.',
          style: helperStyle(context),
        ),
      ],
    );
  }
}

/// Shown instead of the working weight and warmups while the base is missing.
class _BlockedCard extends StatelessWidget {
  const _BlockedCard({required this.onSetBase});

  final VoidCallback onSetBase;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: "Can't calculate yet",
      isError: true,
      children: [
        const Text(
          'Your working weight and warmup sets are blocked until you set the base weight of your equipment above.',
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error),
          ),
          onPressed: onSetBase,
          child: const Text('Set base weight'),
        ),
      ],
    );
  }
}

class _PlatesCard extends StatelessWidget {
  const _PlatesCard({required this.selected, required this.chosen, required this.onChanged});

  final List<double> selected;

  /// False until the user has touched the plates (all sizes are selected by default).
  final bool chosen;
  final ValueChanged<List<double>> onChanged;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Your available plates',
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
        if (!chosen) ...[
          const SizedBox(height: 12),
          FilledButton.tonal(onPressed: () => onChanged(selected), child: const Text('These are my plates')),
        ],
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
      title: 'Your training mode',
      children: [
        Text(mode.name, style: emphasisStyle(context)),
        const SizedBox(height: 4),
        Text(mode.goal),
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
        if (!store.modeChosen) ...[
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () => store.setMode(store.modeIndex),
            child: Text('Keep ${mode.name}'),
          ),
        ],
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
