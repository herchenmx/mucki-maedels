import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/data/app_store.dart';
import 'package:mucki_maedels/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppStore> pumpApp(WidgetTester tester, [Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  final store = await AppStore.load();
  tester.view.physicalSize = const Size(800, 3600); // tall: the whole page is built
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MuckiApp(store: store));
  await tester.pumpAndSettle();
  return store;
}

double sizeOf(WidgetTester tester, Finder f) =>
    tester.renderObject<RenderParagraph>(f.first).text.style?.fontSize ?? -1;

FontWeight? weightOf(WidgetTester tester, Finder f) =>
    tester.renderObject<RenderParagraph>(f.first).text.style?.fontWeight;

Future<void> openExercise(WidgetTester tester, String searchText, String tileText) async {
  await tester.enterText(find.byType(TextField).first, searchText);
  await tester.pumpAndSettle();
  await tester.tap(find.text(tileText).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('list shows families with variants and filters by search', (tester) async {
    await pumpApp(tester);
    expect(find.text('Squat'), findsOneWidget); // family header
    expect(find.text('Olympic barbell'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'hip thrust');
    await tester.pumpAndSettle();
    expect(find.text('Hip thrust'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
  });

  testWidgets('squat: 1RM known -> working weight, per-side load and warmups', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'squat', 'Olympic barbell');

    expect(find.text('Set your max'), findsOneWidget);
    expect(find.text('Working weight'), findsNothing);

    await tester.tap(find.text('Set your max'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '100');
    await tester.pumpAndSettle();
    expect(find.text('Estimated 1RM: 100 kg'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Default mode is Bodybuilding: 70% of 100 = 70 kg on a 20 kg bar.
    expect(find.text('Bodybuilding'), findsWidgets);
    expect(find.text('70 kg'), findsOneWidget);
    expect(find.text('20 kg bar + 25 kg per side (25 kg)'), findsNWidgets(2)); // working card + last loading row
    expect(find.text('8–12 reps · 1:30 min rest'), findsOneWidget);
    // Large muscle, 70 kg -> 3 warmups, then the working sets.
    expect(find.text('Warmup sets'), findsOneWidget);
    expect(find.text('40 kg × 10 reps'), findsOneWidget);
    expect(find.text('50 kg × 6 reps'), findsOneWidget);
    expect(find.text('60 kg × 3 reps'), findsOneWidget);
    expect(find.text('Working sets · 70 kg × 8–12 reps'), findsOneWidget);
    // Numbered circles, one per warmup set.
    for (final n in ['1', '2', '3']) {
      expect(find.widgetWithText(CircleAvatar, n), findsOneWidget);
    }
    // Nothing to change on the first set (empty bar); every later row says what
    // it is measured from.
    expect(find.text('Add 10 kg per side'), findsNothing);
    expect(find.text('From set 1 (10 kg per side):'), findsOneWidget);
    expect(find.text('From set 2 (15 kg per side):'), findsOneWidget);
    expect(find.text('From set 3 (20 kg per side):'), findsOneWidget);
    expect(find.text('Add 5 kg per side'), findsNWidgets(3));
    expect(find.text('or 2× 2.5 kg'), findsWidgets);
  });

  testWidgets('heavy-set route estimates the 1RM with Epley', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'squat', 'Olympic barbell');
    await tester.tap(find.text('Set your max'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My last heavy set'));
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
    await openExercise(tester, 'squat', 'Olympic barbell');
    await tester.tap(find.text('Set your max'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My last heavy set'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '50');
    await tester.enterText(find.byType(TextField).at(1), '20'); // above 12 reps
    await tester.pumpAndSettle();
    expect(find.text('Estimated 1RM: –'), findsOneWidget);
  });

  testWidgets('moving the slider changes mode and working weight', (tester) async {
    final store = await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100}}',
    });
    await openExercise(tester, 'squat', 'Olympic barbell');
    expect(find.text('70 kg'), findsOneWidget);

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChanged!(0); // Max hypertrophy
    await tester.pumpAndSettle();
    expect(store.modeIndex, 0);
    // 90% of 100 = 90 -> plates 70 -> 90 kg.
    expect(find.text('90 kg'), findsOneWidget);
    expect(find.text('3–5 reps · 3 min rest'), findsOneWidget);
  });

  testWidgets('switching the bar from 20 to 15 kg changes the load', (tester) async {
    await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100}}',
    });
    await openExercise(tester, 'squat', 'Olympic barbell');
    await tester.tap(find.text('Edit').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '15 kg'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // 70% of 100 = 70 -> plates 55 -> 70 kg total on a 15 kg bar (27.5 per side).
    expect(find.text('15 kg bar + 27.5 kg per side (25 kg + 2.5 kg)'), findsNWidgets(2)); // working card + last loading row
  });

  testWidgets('dumbbell exercise has no base card and is per dumbbell', (tester) async {
    await pumpApp(tester, {
      'exercise_settings_v1': '{"b-bench-press-dumbbells":{"oneRmKg":30}}',
    });
    await openExercise(tester, 'bench press', 'Dumbbells');
    expect(find.text('Base weight'), findsNothing);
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
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('My exercises'), findsOneWidget);
    expect(find.text('Landmine press'), findsOneWidget);
  });

  testWidgets('strength level: needs bodyweight, then places the max', (tester) async {
    final store = await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":60}}',
    });
    await openExercise(tester, 'squat', 'Olympic barbell');
    expect(find.text('Strength level'), findsOneWidget);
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
    await openExercise(tester, 'squat', 'Olympic barbell');
    expect(find.text('Set your max first.'), findsOneWidget);
  });

  testWidgets('dumbbell levels compare the pair but show per dumbbell', (tester) async {
    await pumpApp(tester, {
      'bodyweight_kg_v1': 60.0,
      // Chest is medium: thresholds 18/33/48/63/78 for the pair. 12 kg each = 24 total.
      'exercise_settings_v1': '{"b-bench-press-dumbbells":{"oneRmKg":12}}',
    });
    await openExercise(tester, 'bench press', 'Dumbbells');
    expect(find.text('Beginner'), findsOneWidget);
    expect(find.text('40% of the way to Novice (needs 16.5 kg each 1RM).'), findsOneWidget);
  });

  testWidgets('plates card: only for plate equipment, and it drives the brackets', (tester) async {
    final store = await pumpApp(tester, {
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100}}',
    });
    await openExercise(tester, 'squat', 'Olympic barbell');
    expect(find.text('Available plates'), findsOneWidget);
    expect(find.text('20 kg bar + 25 kg per side (25 kg)'), findsNWidgets(2)); // working card + last loading row

    await tester.tap(find.widgetWithText(FilterChip, '25 kg'));
    await tester.pumpAndSettle();
    expect(store.plates.contains(25), isFalse);
    expect(find.text('20 kg bar + 25 kg per side (20 kg + 5 kg)'), findsNWidgets(2)); // working card + last loading row
  });

  testWidgets('no plates card for dumbbells or selectorised machines', (tester) async {
    await pumpApp(tester);
    await openExercise(tester, 'lat pulldown', 'Lat pulldown');
    expect(find.text('Available plates'), findsNothing);
  });

  testWidgets('sled is loaded per side with plates in brackets', (tester) async {
    await pumpApp(tester, {
      'exercise_settings_v1': '{"b-leg-press-sled":{"oneRmKg":200}}',
    });
    await openExercise(tester, 'sled', 'Leg press (Sled)');
    expect(find.text('Available plates'), findsOneWidget);
    // 70% of 200 = 140 on a 30 kg sled -> 55 kg a side = 2x 25 + 5.
    expect(find.text('30 kg base + 55 kg per side (2× 25 kg + 5 kg)'), findsNWidgets(2)); // working card + last loading row
  });

  testWidgets('list hierarchy: group header > exercise names > variants', (tester) async {
    await pumpApp(tester, {
      'custom_exercises_v1': '[{"id":"c-1","name":"Zercher squat","equipment":"barbell","muscle":"quadriceps"}]',
    });
    final group = sizeOf(tester, find.text('My exercises'));
    final family = sizeOf(tester, find.text('Squat')); // has variants
    final single = sizeOf(tester, find.text('Front squat')); // no variants
    final custom = sizeOf(tester, find.text('Zercher squat'));
    final variant = sizeOf(tester, find.text('Olympic barbell'));

    expect(find.text('Built-in exercises'), findsOneWidget);
    // An exercise name looks the same whether or not it has variants.
    expect(family, single);
    expect(custom, single);
    expect(weightOf(tester, find.text('Squat')), weightOf(tester, find.text('Front squat')));
    // Hierarchy: group header > exercise name > variant.
    expect(group, greaterThan(family));
    expect(family, greaterThan(variant));
  });

  testWidgets('exercise page: every section header is bigger than what is inside it', (tester) async {
    await pumpApp(tester, {
      'bodyweight_kg_v1': 55.0,
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100}}',
    });
    await openExercise(tester, 'squat', 'Olympic barbell');

    final headers = ['Your max', 'Strength level', 'Base weight', 'Available plates', 'Training mode', 'Warmup sets'];
    final sizes = [for (final h in headers) sizeOf(tester, find.text(h))];
    // Same style for all headers.
    expect(sizes.toSet().length, 1, reason: '$sizes');
    // And bigger than the highlighted values inside the cards.
    final header = sizes.first;
    expect(header, greaterThan(sizeOf(tester, find.text('100 kg'))));
    expect(header, greaterThan(sizeOf(tester, find.text('20 kg'))));
    expect(header, greaterThan(sizeOf(tester, find.text('Bodybuilding').first)));
    expect(header, greaterThan(sizeOf(tester, find.text('Add 5 kg per side').first)));
  });

  testWidgets('exercise page order: max, mode, base, plates, the rest, strength level last', (tester) async {
    await pumpApp(tester, {
      'bodyweight_kg_v1': 55.0,
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":100}}',
    });
    await openExercise(tester, 'squat', 'Olympic barbell');

    final order = [
      'Your max',
      'Training mode',
      'Base weight',
      'Available plates',
      'Working weight',
      'Warmup sets',
      'Strength level',
    ];
    final tops = [for (final t in order) tester.getTopLeft(find.text(t)).dy];
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i], greaterThan(tops[i - 1]), reason: '${order[i]} should come after ${order[i - 1]}');
    }
  });
}
