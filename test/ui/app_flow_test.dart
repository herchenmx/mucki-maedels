import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/data/app_store.dart';
import 'package:mucki_maedels/domain/training_mode.dart';
import 'package:mucki_maedels/main.dart';
import 'package:mucki_maedels/ui/rest_timer.dart';
import 'package:mucki_maedels/ui/section_card.dart';
import 'package:mucki_maedels/ui/workout_card.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mucki_maedels/platform/platform.dart';

import '../fake_platform.dart';

const allPlates = ['0.25', '0.5', '1.0', '2.5', '5.0', '10.0', '15.0', '20.0', '25.0'];

/// Plates are never assumed, so tests start with every size unless they say otherwise.
Future<AppStore> pumpApp(
  WidgetTester tester, [
  Map<String, Object> initial = const {},
  bool plates = true,
]) async {
  SharedPreferences.setMockInitialValues({if (plates) 'plates_available_v1': allPlates, ...initial});
  final store = await AppStore.load();
  tester.view.physicalSize = const Size(800, 5200); // tall: the whole page is built
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MuckiApp(store: store));
  await tester.pumpAndSettle();
  return store;
}

/// A card's headline (the checklist at the top repeats some of the wording).
Finder header(String title) => find.descendant(
      of: find.byType(SectionCard),
      matching: find.byWidgetPredicate((w) => w is Text && w.data == title && w.style?.fontSize != null),
    );

double sizeOf(WidgetTester tester, Finder f) =>
    tester.renderObject<RenderParagraph>(f.first).text.style?.fontSize ?? -1;

FontWeight? weightOf(WidgetTester tester, Finder f) =>
    tester.renderObject<RenderParagraph>(f.first).text.style?.fontWeight;

/// Taps [tileText] in the list; with [variant], also picks that chip in the sheet.
Future<void> openExercise(WidgetTester tester, String searchText, String tileText, [String? variant]) async {
  await tester.enterText(find.byType(TextField).first, searchText);
  await tester.pumpAndSettle();
  await tester.tap(find.text(tileText).first);
  await tester.pumpAndSettle();
  if (variant != null) {
    await tester.tap(find.widgetWithText(ChoiceChip, variant).evaluate().isNotEmpty
        ? find.widgetWithText(ChoiceChip, variant)
        : find.textContaining('$variant · 1RM'));
    await tester.pumpAndSettle();
  }
}

/// Ticks (or unticks) the workout step called [title].
Future<void> tick(WidgetTester tester, String title) async {
  await tester.tap(find.byKey(tickKey(title)));
  await tester.pumpAndSettle();
}

Future<void> setBaseViaUi(WidgetTester tester, String kg) async {
  await tester.tap(find.text('Set base weight').first);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, kg);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('list shows families and offers their variants as chips', (tester) async {
    await pumpApp(tester);
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Olympic barbell'), findsNothing); // variants are not listed
    await tester.tap(find.text('Squat'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNWidgets(4));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Smith machine'));
    await tester.pumpAndSettle();
    expect(find.text('Squat (Smith machine)'), findsOneWidget);
  });

  testWidgets('list filters by search', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField).first, 'hip thrust');
    await tester.pumpAndSettle();
    expect(find.text('Hip thrust'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
  });

  testWidgets('squat: 1RM known -> working weight, per-side load and warmups', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');

    expect(find.text('Set your max'), findsOneWidget);
    expect(find.text('Working weight'), findsNothing);

    await tester.tap(find.text('Set your max'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '100');
    await tester.pumpAndSettle();
    expect(find.text('Estimated 1RM: 100 kg'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // The base is never assumed: nothing is calculated until it is set.
    expect(find.text('Working weight'), findsNothing);
    expect(find.text('Required: not set yet'), findsOneWidget);
    await setBaseViaUi(tester, '20');

    // Default mode is Bodybuilding: 70% of 100 = 70 kg on a 20 kg base.
    expect(find.text('Bodybuilding'), findsWidgets);
    expect(find.text('70 kg'), findsOneWidget);
    expect(find.textContaining('20 kg base + 25 kg per side (1× 25 kg or '), findsOneWidget);
    expect(find.text('4 sets · 8–12 reps · 1:30 min rest'), findsOneWidget);

    // The workout: prep, 3 warmups (large muscle, 70 kg), 3 normal sets, with rests.
    expect(find.text('Your workout'), findsOneWidget);
    expect(find.textContaining("here's your workout"), findsOneWidget);
    expect(find.text('Prep your equipment for warmup set #1'), findsOneWidget);
    expect(find.textContaining('Add 10 kg per side (1× 10 kg or 2× 5 kg'), findsOneWidget);
    expect(find.text('Warmup set #1'), findsOneWidget);
    expect(find.text('40 kg (= 10 kg × 2 + 20 kg base) × 10 reps'), findsOneWidget);
    expect(find.text('50 kg (= 15 kg × 2 + 20 kg base) × 6 reps'), findsOneWidget);
    expect(find.text('60 kg (= 20 kg × 2 + 20 kg base) × 3 reps'), findsOneWidget);
    expect(find.text('Rest & prep your equipment for warmup set #2'), findsOneWidget);
    expect(find.text('Rest & prep your equipment for normal set #1'), findsOneWidget);
    expect(find.textContaining('Rest 1 min. Keep what you have on the bar and add 5 kg per side (1× 5 kg or 2× 2.5 kg'),
        findsNWidgets(3));
    for (final n in [1, 2, 3, 4]) {
      expect(find.text('Normal set #$n of 4'), findsOneWidget);
    }
    expect(find.text('70 kg (= 25 kg × 2 + 20 kg base) × 8–12 reps'), findsNWidgets(4));
    // Same weight again: just rest.
    expect(find.text('Rest before normal set #2'), findsOneWidget);
    expect(find.text('Rest before normal set #3'), findsOneWidget);
    expect(find.text('Rest before normal set #4'), findsOneWidget);
    expect(find.text('Rest 1:30 min'), findsNWidgets(3));
  });

  testWidgets('heavy-set route estimates the 1RM with Epley', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    await tester.tap(find.text('Set your max'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Heavy set'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '50');
    await tester.enterText(find.byType(TextField).at(1), '6');
    await tester.pumpAndSettle();
    expect(find.text('Estimated 1RM: 60 kg'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Estimated 1RM from 50 kg × 6'), findsOneWidget);
  });

  testWidgets('save is disabled for invalid input', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    await tester.tap(find.text('Set your max'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Heavy set'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '50');
    await tester.enterText(find.byType(TextField).at(1), '20'); // above 12 reps
    await tester.pumpAndSettle();
    expect(find.text('Estimated 1RM: –'), findsOneWidget);
  });

  testWidgets('moving the slider changes mode and working weight', (tester) async {
    final store = await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.text('70 kg'), findsOneWidget);

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChanged!(0); // Max hypertrophy
    await tester.pumpAndSettle();
    expect(store.modeIndexFor('b-squat-olympic-barbell'), 0);
    expect(store.modeIndexFor('b-front-squat'), 2); // only this exercise
    // 90% of 100 = 90 -> plates 70 -> 90 kg.
    expect(find.text('90 kg'), findsOneWidget);
    expect(find.text('6 sets · 3–5 reps · 3 min rest'), findsOneWidget);
  });

  testWidgets('switching the bar from 20 to 15 kg changes the load', (tester) async {
    await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    await tester.tap(find.byTooltip('Edit').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '15 kg'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // 70% of 100 = 70 -> plates 55 -> 70 kg total on a 15 kg bar (27.5 per side).
    expect(find.textContaining('15 kg base + 27.5 kg per side (1× 25 kg + 1× 2.5 kg'), findsOneWidget);
  });

  testWidgets('dumbbell exercise has no base card and is per dumbbell', (tester) async {
    await pumpApp(tester, {
      'exercise_settings_v1': '{"b-bench-press-dumbbells":{"oneRmKg":30}}',
    });
    await openExercise(tester, 'bench press', 'Bench press', 'Dumbbells');
    expect(find.text('Your equipment base weight'), findsNothing);
    expect(find.text('per dumbbell'), findsOneWidget);
  });

  testWidgets('create a custom exercise, it opens and shows in the list', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('Custom exercise'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create exercise'));
    await tester.pumpAndSettle();
    expect(find.text('Give the exercise a name.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Landmine press');
    await tester.tap(find.text('Main muscle group'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shoulders · small').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create exercise'));
    await tester.pumpAndSettle();

    expect(store.customExercises.single.name, 'Landmine press');
    // Landed on the new exercise's page.
    expect(find.text('Set your max'), findsOneWidget);
    // No back arrow: this is the phone's back button / gesture.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(find.text('My exercises'), findsOneWidget);
    expect(find.text('Landmine press'), findsOneWidget);
  });

  testWidgets('strength level: needs bodyweight, then places the max', (tester) async {
    final store = await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":60,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.text('Your results'), findsOneWidget);
    expect(find.text('Set bodyweight'), findsOneWidget);

    await tester.tap(find.text('Set bodyweight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '55');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.bodyweightKg, 55);
    expect(find.text('Novice'), findsOneWidget);
    expect(find.text('47% of the way to Intermediate (needs 71.5 kg 1RM).'), findsOneWidget);
  });

  testWidgets('strength level without a max asks for the max first', (tester) async {
    await pumpApp(tester, {'bodyweight_kg_v1': 55.0});
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.text('Set your max first.'), findsOneWidget);
  });

  testWidgets('dumbbell levels compare the pair but show per dumbbell', (tester) async {
    await pumpApp(tester, {
      'bodyweight_kg_v1': 60.0,
      // Chest is medium: thresholds 18/33/48/63/78 for the pair. 12 kg each = 24 total.
      'exercise_settings_v1': '{"b-bench-press-dumbbells":{"oneRmKg":12}}',
    });
    await openExercise(tester, 'bench press', 'Bench press', 'Dumbbells');
    expect(find.text('Beginner'), findsOneWidget);
    expect(find.text('40% of the way to Novice (needs 16.5 kg each 1RM).'), findsOneWidget);
  });

  testWidgets('plates card: only for plate equipment, and it drives the brackets', (tester) async {
    final store = await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(header('Your available plates'), findsOneWidget);
    expect(find.textContaining('20 kg base + 25 kg per side (1× 25 kg'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, '25 kg'));
    await tester.pumpAndSettle();
    expect(store.plates.contains(25), isFalse);
    expect(find.textContaining('20 kg base + 25 kg per side (1× 20 kg + 1× 5 kg'), findsOneWidget);
  });

  testWidgets('no plates card for dumbbells or selectorised machines', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'lat pulldown', 'Lat pulldown');
    expect(find.text('Your available plates'), findsNothing);
  });

  testWidgets('sled is loaded per side with plates in brackets', (tester) async {
    await pumpApp(tester, {
      'exercise_settings_v1': '{"b-leg-press-sled":{"oneRmKg":200,"baseKg":30}}',
    });
    await openExercise(tester, 'sled', 'Leg press (Sled)');
    expect(header('Your available plates'), findsOneWidget);
    // 70% of 200 = 140 on a 30 kg sled -> 55 kg a side = 2x 25 + 5.
    expect(find.textContaining('30 kg base + 55 kg per side (2× 25 kg + 1× 5 kg'), findsOneWidget);
  });

  testWidgets('list hierarchy: group header > exercise names > variants', (tester) async {
    await pumpApp(tester, {
      'custom_exercises_v1': '[{"id":"c-1","name":"Zercher squat","equipment":"barbell","muscle":"quadriceps"}]',
    });
    final group = sizeOf(tester, find.text('My exercises'));
    final family = sizeOf(tester, find.text('Squat')); // has variants
    final single = sizeOf(tester, find.text('Front squat')); // no variants
    final custom = sizeOf(tester, find.text('Zercher squat'));

    expect(find.text('Built-in exercises'), findsOneWidget);
    // An exercise name looks the same whether or not it has variants.
    expect(family, single);
    expect(custom, single);
    expect(weightOf(tester, find.text('Squat')), weightOf(tester, find.text('Front squat')));
    // Hierarchy: group header > exercise name.
    expect(group, greaterThan(family));
  });

  testWidgets('exercise page: every section header is bigger than what is inside it', (tester) async {
    await pumpApp(tester, {
      'bodyweight_kg_v1': 55.0,
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');

    final headers = ['Your max', 'Your results', 'Your equipment base weight', 'Your available plates', 'Your training mode', 'Your workout'];
    final sizes = [for (final h in headers) sizeOf(tester, header(h))];
    // Same style for all headers.
    expect(sizes.toSet().length, 1, reason: '$sizes');
    // And bigger than the highlighted values inside the cards.
    final headerSize = sizes.first;
    expect(headerSize, greaterThan(sizeOf(tester, find.text('100 kg'))));
    expect(headerSize, greaterThan(sizeOf(tester, find.text('20 kg'))));
    expect(headerSize, greaterThan(sizeOf(tester, find.text('Bodybuilding').first)));
    expect(headerSize, greaterThan(sizeOf(tester, find.text('Normal set #1 of 4').first)));
  });

  testWidgets('exercise page order: max, mode, base, plates, the rest, strength level last', (tester) async {
    await pumpApp(tester, {
      'bodyweight_kg_v1': 55.0,
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');

    final order = [
      'Your max',
      'Your training mode',
      'Your equipment base weight',
      'Your available plates',
      'Your workout',
      'Working weight',
      'Your results',
    ];
    final tops = [for (final t in order) tester.getTopLeft(t == 'Working weight' ? find.text(t) : header(t)).dy];
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i], greaterThan(tops[i - 1]), reason: '${order[i]} should come after ${order[i - 1]}');
    }
  });

  testWidgets('no chips under the exercise title', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.text('Quadriceps · large'), findsNothing);
    expect(find.byType(Chip), findsNothing);
  });

  testWidgets('missing base weight is an error and blocks the calculation', (tester) async {
    final store = await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(store.settingsFor('b-squat-olympic-barbell').baseKg, isNull); // nothing pre-filled
    expect(find.text('Required: not set yet'), findsOneWidget);
    expect(find.text("Can't calculate yet"), findsOneWidget);
    expect(find.text('Working weight'), findsNothing);
    expect(find.text('Your workout'), findsNothing);
    expect(find.text('Set your equipment base weight first.'), findsOneWidget); // strength card too

    await tester.tap(find.text('Set base weight').first);
    await tester.pumpAndSettle();
    // Empty field, and Save stays disabled until something valid is typed.
    expect(tester.widget<TextField>(find.byType(TextField).last).controller!.text, '');
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNull);
    await tester.enterText(find.byType(TextField).last, '20');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Required: not set yet'), findsNothing);
    expect(find.text("Can't calculate yet"), findsNothing);
    expect(find.text('Working weight'), findsOneWidget);
    expect(find.text('Your workout'), findsOneWidget);
  });

  testWidgets('zero is a valid base weight (nothing on the equipment)', (tester) async {
    final store = await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    await setBaseViaUi(tester, '0');
    expect(store.settingsFor('b-squat-olympic-barbell').baseKg, 0);
    expect(find.text('Working weight'), findsOneWidget);
  });

  testWidgets('all input goes through the same bottom sheet, never a dialog', (tester) async {
    await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');

    await tester.tap(find.byTooltip('Edit').last); // base weight
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(BackdropFilter), findsOneWidget); // blurred page behind the sheet
    expect(find.text('Your equipment base weight'), findsNWidgets(2)); // card + sheet title
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);

    await tester.tap(find.byTooltip('Edit').first); // max
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('every training mode says what it is for', (tester) async {
    final store = await pumpApp(tester);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    for (var i = 0; i < trainingModes.length; i++) {
      await store.setMode('b-squat-olympic-barbell', i);
      await tester.pumpAndSettle();
      expect(find.text(trainingModes[i].goal), findsOneWidget);
    }
    expect(trainingModes.map((m) => m.goal).toSet().length, trainingModes.length);
  });

  testWidgets('checklist ticks turn to the accent colour as inputs are completed', (tester) async {
    Iterable<Color?> tickColors() => tester.widgetList<Icon>(find.byIcon(Icons.check)).map((i) => i.color);

    await pumpApp(tester, const {}, false);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    final scheme = Theme.of(tester.element(find.byType(Scaffold).last)).colorScheme;
    expect(tickColors().length, 4); // max, mode, base, plates
    expect(tickColors().every((c) => c == scheme.onSurface), isTrue);

    // Plates and mode are ticked once the user has chosen them.
    await tester.tap(find.widgetWithText(FilterChip, '10 kg'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep Bodybuilding'));
    await tester.pumpAndSettle();
    expect(tickColors().where((c) => c == scheme.primary).length, 2);
    expect(find.text('Keep Bodybuilding'), findsNothing);

    // Max and base.
    await tester.tap(find.text('Set your max'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '100');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(tickColors().where((c) => c == scheme.primary).length, 3);
    await setBaseViaUi(tester, '20');
    expect(tickColors().every((c) => c == scheme.primary), isTrue);
  });

  testWidgets('checklist leaves out what the equipment does not have', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'bench press', 'Bench press', 'Dumbbells');
    expect(find.byIcon(Icons.check), findsNWidgets(2)); // max + mode only
    expect(find.textContaining("equipment's base weight"), findsNothing);
    expect(find.text('Setting things up'), findsOneWidget);
  });

  testWidgets('each checklist item explains itself behind its (i)', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.textContaining('structure of your exercise'), findsNothing);
    await tester.tap(find.byTooltip('About: Your training mode'));
    await tester.pumpAndSettle();
    expect(find.textContaining('structure of your exercise'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.textContaining('structure of your exercise'), findsNothing);
  });

  testWidgets('no back arrow on the exercise page; edit is a pencil only', (tester) async {
    await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.byTooltip('Back'), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.byTooltip('Edit'), findsNWidgets(2)); // max + base
  });

  testWidgets('"I don\'t know": bodyweight + level slider replace the max', (tester) async {
    final store = await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.text("I don't know"), findsOneWidget);

    await tester.tap(find.text("I don't know"));
    await tester.pumpAndSettle();
    expect(find.text('Estimated 1RM: –'), findsOneWidget); // needs a bodyweight first
    await tester.enterText(find.byType(TextField).last, '55');
    await tester.pumpAndSettle();
    tester.widget<Slider>(find.byType(Slider).last).onChanged!(2); // Intermediate
    await tester.pumpAndSettle();
    // Large muscle, Intermediate: 55 kg x (0.5 + 2 x 0.4) = 71.5 kg.
    expect(find.text('Estimated 1RM: 71.5 kg'), findsOneWidget);
    await tester.tap(find.text('Use this estimate'));
    await tester.pumpAndSettle();

    final saved = store.settingsFor('b-squat-olympic-barbell');
    expect(saved.oneRmKg, 71.5);
    expect(saved.levelGuess, 2);
    expect(saved.baseKg, 20);
    expect(store.bodyweightKg, 55);
    expect(find.text('Estimated from your bodyweight (55 kg) and your own guess: Intermediate.'), findsOneWidget);
    expect(find.text('Working weight'), findsOneWidget); // the rest works off the estimate
    expect(find.text('This is the level you picked yourself, so there is nothing to compare yet.'), findsOneWidget);

    // The pencil reopens the guess; entering a real max replaces it.
    expect(find.text('Change my guess'), findsNothing);
    await tester.tap(find.byTooltip('Edit').first);
    await tester.pumpAndSettle();
    expect(find.text('Use this estimate'), findsOneWidget);
    await tester.tap(find.text('My 1RM'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '60');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.settingsFor('b-squat-olympic-barbell').levelGuess, isNull);
    expect(store.settingsFor('b-squat-olympic-barbell').oneRmKg, 60);
  });

  testWidgets('no plates are assumed: required until one size is ticked, and it blocks the maths', (tester) async {
    final store = await pumpApp(
      tester,
      {'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}'},
      false,
    );
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(store.plates, isEmpty);
    expect(tester.widgetList<FilterChip>(find.byType(FilterChip)).any((c) => c.selected), isFalse);
    expect(find.text('Required: none selected yet'), findsOneWidget);
    expect(find.text("Can't calculate yet"), findsOneWidget);
    expect(find.text('Working weight'), findsNothing);
    expect(find.text('Your workout'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, '10 kg'));
    await tester.tap(find.widgetWithText(FilterChip, '15 kg'));
    await tester.pumpAndSettle();
    expect(find.text('Required: none selected yet'), findsNothing);
    expect(find.text("Can't calculate yet"), findsNothing);
    expect(find.text('Working weight'), findsOneWidget);

    // Unticking the last size is allowed and brings the warning back.
    await tester.tap(find.widgetWithText(FilterChip, '10 kg'));
    await tester.tap(find.widgetWithText(FilterChip, '15 kg'));
    await tester.pumpAndSettle();
    expect(find.text('Required: none selected yet'), findsOneWidget);
  });

  testWidgets('scenario: 71.5 kg max, strength endurance, 20 kg base, 10 + 15 kg plates', (tester) async {
    await pumpApp(
      tester,
      {
        'training_mode_v1': 3,
        'plates_available_v1': ['10.0', '15.0'],
        'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":71.5,"baseKg":20}}',
      },
      false,
    );
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    // 55% of 71.5 = 39.3 -> 40 kg: 10 kg a side, with the plates counted.
    expect(find.text('40 kg'), findsOneWidget);
    expect(find.text('20 kg base + 10 kg per side (1× 10 kg)'), findsOneWidget);
    expect(find.text('3 sets · 12–15 reps · 1 min rest'), findsOneWidget);
    expect(find.text('Normal set #3 of 3'), findsOneWidget);
    // Only 10 and 15 kg plates: both warmups would be the empty bar, so there is one.
    expect(find.text('Warmup set #1'), findsOneWidget);
    expect(find.text('Warmup set #2'), findsNothing);
    expect(find.text('Nothing to add: just the empty equipment'), findsOneWidget);
    expect(find.text('20 kg (= just the base) × 10 reps'), findsOneWidget);
    expect(find.text('Rest & prep your equipment for normal set #1'), findsOneWidget);
    expect(find.text('Rest 1 min. Keep what you have on the bar and add 10 kg per side (1× 10 kg)'), findsOneWidget);
    expect(find.text('40 kg (= 10 kg × 2 + 20 kg base) × 12–15 reps'), findsNWidgets(3));
  });

  testWidgets('workout: tick steps, the shifted weight adds up, reset clears it', (tester) async {
    final store = await pumpApp(tester, {
      'training_mode_v1': 3,
      'plates_available_v1': ['10.0', '15.0'],
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":71.5,"baseKg":20}}',
    }, false);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.text('0 kg shifted'), findsOneWidget);

    // Tapping the row does nothing: only the box ticks.
    await tester.tap(find.text('Normal set #1 of 3'));
    await tester.pumpAndSettle();
    expect(find.text('How many reps did you do?'), findsNothing);

    // Only sets have a tick box: prep and rest are just instructions.
    expect(find.byKey(tickKey('Prep your equipment for warmup set #1')), findsNothing);
    expect(find.byKey(tickKey('Rest before normal set #2')), findsNothing);
    expect(find.byType(Checkbox), findsNWidgets(4)); // 1 warmup + 3 normal sets

    // A warmup set asks for the reps like a normal one.
    await tick(tester, 'Warmup set #1');
    expect(find.text('How many reps did you do?'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('200 kg shifted'), findsOneWidget); // empty bar x 10
    await tick(tester, 'Warmup set #1');

    // A normal set: chips from the range plus a field.
    await tick(tester, 'Normal set #1 of 3');
    for (final r in ['12', '13', '14', '15']) {
      expect(find.widgetWithText(ChoiceChip, r), findsOneWidget);
    }
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Done')).onPressed, isNull);
    await tester.tap(find.widgetWithText(ChoiceChip, '12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('You did 12 reps'), findsOneWidget);
    expect(find.text('480 kg shifted'), findsOneWidget); // 40 kg x 12, base included

    // More reps than the range: type them.
    await tick(tester, 'Normal set #2 of 3');
    await tester.enterText(find.byType(TextField).last, '17');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('You did 17 reps'), findsOneWidget);
    expect(find.text('1160 kg shifted'), findsOneWidget); // + 40 x 17
    expect(find.textContaining('sets done'), findsOneWidget);

    // Dismissing the sheet ticks nothing.
    await tick(tester, 'Normal set #3 of 3');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('1160 kg shifted'), findsOneWidget);

    // Unticking takes it off again (no prompt).
    await tick(tester, 'Normal set #2 of 3');
    expect(find.text('480 kg shifted'), findsOneWidget);
    expect(find.text('You did 17 reps'), findsNothing);

    await tester.tap(find.text('Reset ticks'));
    await tester.pumpAndSettle();
    expect(find.text('0 kg shifted'), findsOneWidget);
    expect(find.text('Reset ticks'), findsNothing);
    expect(store.doneSteps('b-squat-olympic-barbell', 0), isEmpty);
  });

  testWidgets('ticking a set starts the rest countdown, which goes away when done', (tester) async {
    var now = DateTime(2026, 12, 22, 10);
    restClock = () => now;
    final fake = FakePlatform();
    platform = fake;
    addTearDown(() => restClock = DateTime.now);
    Future<void> pass(int seconds) async {
      now = now.add(Duration(seconds: seconds));
      await tester.pump(const Duration(milliseconds: 300));
    }

    Future<void> doSet(String title) async {
      await tick(tester, title);
      await tester.enterText(find.byType(TextField).last, '10');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    }

    await pumpApp(tester, {
      'training_mode_v1': 2, // 1:30 rest, warmups 1 min
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.byKey(restTimerKey), findsNothing);

    await doSet('Warmup set #1');
    expect(find.text('Rest 1:00'), findsOneWidget);
    expect(fake.screenOn, isTrue);
    expect(tester.getCenter(find.byKey(restTimerKey)).dx, 400); // top centre
    expect(tester.getCenter(find.byKey(restTimerKey)).dy, lessThan(80));
    await pass(59);
    expect(find.text('Rest 0:01'), findsOneWidget);
    await pass(2);
    expect(find.byKey(restTimerKey), findsNothing);
    expect(fake.screenOn, isFalse);

    await doSet('Normal set #1 of 4');
    expect(find.text('Rest 1:30'), findsOneWidget);
    await tick(tester, 'Normal set #1 of 4'); // unticking cancels it
    expect(find.byKey(restTimerKey), findsNothing);
    expect(fake.screenOn, isFalse);

    // Leaving the page lets the screen sleep again.
    await doSet('Normal set #2 of 4');
    expect(fake.screenOn, isTrue);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(fake.screenOn, isFalse);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');

    await doSet('Normal set #4 of 4'); // nothing comes after the last set
    expect(find.byKey(restTimerKey), findsNothing);
  });

  testWidgets('list subline: muscle group first, then equipment', (tester) async {
    await pumpApp(tester);
    expect(find.text('Quadriceps · Barbell'), findsWidgets); // front squat, trap-bar deadlift
    expect(find.text('Barbell · Quadriceps'), findsNothing);
  });

  testWidgets('ticking the last set scrolls on to the results', (tester) async {
    await pumpApp(tester, {
      'training_mode_v1': 4,
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100,"baseKg":20}}',
    });
    tester.view.physicalSize = const Size(400, 800); // a phone
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    final titles = tester
        .widget<WorkoutCard>(find.byType(WorkoutCard))
        .steps
        .where((s) => s.isSet)
        .map((s) => s.title)
        .toList();
    final results = find.text('Your results');
    for (final title in titles) {
      expect(tester.getTopLeft(results).dy, greaterThan(400), reason: 'no jump before $title');
      await tester.ensureVisible(find.byKey(tickKey(title)));
      await tester.pumpAndSettle();
      await tick(tester, title);
      await tester.enterText(find.byType(TextField).last, '10');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    }
    // The results card is last: the page is now at its end, with the card on screen.
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    expect(position.pixels, position.maxScrollExtent);
    expect(tester.getBottomLeft(find.textContaining('sets done')).dy, lessThan(800));
  });

  testWidgets('customise sets, reps and rest; then the working weight is yours to set', (tester) async {
    final store = await pumpApp(tester, {
      'training_mode_v1': 3,
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":71.5,"baseKg":20}}',
    });
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    expect(find.text('3 sets · 12–15 reps · 55% of 1RM · 1 min rest'), findsOneWidget);
    expect(find.text('Set my own weight'), findsNothing); // not before something is customised

    await tester.tap(find.text('Customise sets, reps and rest'));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '5'); // sets
    await tester.enterText(fields.at(1), '8'); // reps from
    await tester.enterText(fields.at(2), '10'); // reps to
    await tester.enterText(fields.at(3), '90'); // rest
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.settingsFor('b-squat-olympic-barbell').isCustomised, isTrue);
    expect(find.text('5 sets · 8–10 reps · 55% of 1RM · 1:30 min rest'), findsOneWidget);
    expect(find.text('Some of these are your own numbers.'), findsOneWidget);
    // The timeline follows: 5 normal sets with the new reps and rest.
    expect(find.text('Normal set #5 of 5'), findsOneWidget);
    expect(find.text('Normal set #6 of 6'), findsNothing);
    expect(find.textContaining('× 8–10 reps'), findsNWidgets(5));
    expect(find.text('Rest 1:30 min'), findsWidgets);

    // Now the working weight can be set (calculated: 40 kg on a 20 kg base).
    await tester.tap(find.text('Set my own weight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '60');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.settingsFor('b-squat-olympic-barbell').workingKg, 60);
    expect(find.text('60 kg'), findsOneWidget);
    expect(find.text('Working weight · your own'), findsOneWidget);
    expect(find.text('Normal set #1 of 5'), findsOneWidget);
    expect(find.textContaining('60 kg (= 20 kg × 2 + 20 kg base) × 8–10 reps'), findsNWidgets(5));

    // Back to the mode's numbers: the own weight is ignored again.
    await tester.tap(find.text('Change my numbers'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Use the numbers of'));
    await tester.pumpAndSettle();
    expect(store.settingsFor('b-squat-olympic-barbell').isCustomised, isFalse);
    expect(find.text('40 kg'), findsOneWidget);
    expect(find.text('Set my own weight'), findsNothing);
    expect(find.text('Normal set #3 of 3'), findsOneWidget);
  });

  testWidgets('own working weight snaps to what the plates can load', (tester) async {
    await pumpApp(tester, {
      'training_mode_v1': 3,
      'plates_available_v1': ['10.0'],
      'exercise_settings_v1':
          '{"b-squat-olympic-barbell":{"oneRmKg":71.5,"baseKg":20,"workingKg":57,"tweaks":{"sets":2}}}',
    }, false);
    await openExercise(tester, 'squat', 'Squat', 'Olympic barbell');
    // 57 kg is about 18.75 kg a side; with only 10 kg plates the closest is 20 a side = 60 kg.
    expect(find.text('Working weight · your own'), findsOneWidget);
    expect(find.text('60 kg'), findsOneWidget);
  });

  testWidgets('own sets, reps and rest belong to one exercise only', (tester) async {
    final store = await pumpApp(tester, {
      'training_mode_v1': 3,
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":71.5,"baseKg":20,"tweaks":{"sets":5}},'
          '"b-front-squat":{"oneRmKg":60,"baseKg":20}}',
    });
    expect(store.modeFor('b-squat-olympic-barbell').sets, 5);
    expect(store.modeFor('b-front-squat').sets, 3);
    expect(store.modeFor('b-front-squat').restSeconds, 60);
    await openExercise(tester, 'front squat', 'Front squat');
    expect(find.text('Customise sets, reps and rest'), findsOneWidget); // nothing customised here
    expect(find.text('Some of these are your own numbers.'), findsNothing);
    expect(find.text('Normal set #3 of 3'), findsOneWidget);
  });
}
