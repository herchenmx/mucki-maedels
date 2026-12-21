import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mucki_maedels/data/app_store.dart';
import 'package:mucki_maedels/main.dart';
import 'package:mucki_maedels/platform/platform.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakePlatform implements BackupPlatform {
  SaveOutcome outcome = SaveOutcome.saved;
  String? pickResult;
  String permission = 'default';
  String permissionAfterAsk = 'granted';
  final saved = <(String, String)>[];
  final notifications = <String>[];

  @override
  Future<SaveOutcome> saveBackup(String filename, String contents) async {
    saved.add((filename, contents));
    return outcome;
  }

  @override
  Future<String?> pickBackup() async => pickResult;
  @override
  Future<bool?> requestPersistence() async => true;
  @override
  String get notificationPermission => permission;
  @override
  Future<String> requestNotificationPermission() async => permission = permissionAfterAsk;
  @override
  Future<bool> notify(String title, String body) async {
    notifications.add(title);
    return true;
  }

  @override
  Future<void> syncReminderState({
    required bool enabled,
    required DateTime? lastExport,
    required DateTime baseline,
    required DateTime? lastNotified,
  }) async {}
  @override
  void onAppVisible(void Function() callback) {}
}

Future<(AppStore, FakePlatform)> pump(
  WidgetTester tester, {
  Map<String, Object> initial = const {},
  DateTime? now,
}) async {
  final fake = FakePlatform();
  platform = fake;
  SharedPreferences.setMockInitialValues({
    'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":80,"baseKg":20}}',
    ...initial,
  });
  final store = await AppStore.load(clock: now == null ? null : () => now);
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MuckiApp(store: store));
  await tester.pumpAndSettle();
  return (store, fake);
}

void main() {
  testWidgets('start page explains that the data lives on the device', (tester) async {
    await pump(tester);
    expect(find.text('Your data is yours'), findsOneWidget);
    expect(find.textContaining('does not use databases'), findsOneWidget);
    expect(find.textContaining('nothing leaves your device'), findsOneWidget);
    expect(find.textContaining('every 7 days'), findsWidgets);
    expect(find.text('Last backup: never'), findsOneWidget);
    expect(find.text('Export backup'), findsOneWidget);
    expect(find.text('Import backup'), findsOneWidget);
    expect(find.textContaining('promised to keep'), findsOneWidget);
    // Both reminders are the user's choice: off by default.
    expect(tester.widgetList<CheckboxListTile>(find.byType(CheckboxListTile)).map((c) => c.value), [false, false]);
  });

  testWidgets('a finished export counts, a cancelled one does not', (tester) async {
    final (store, fake) = await pump(tester);
    fake.outcome = SaveOutcome.cancelled;
    await tester.tap(find.text('Export backup'));
    await tester.pumpAndSettle();
    expect(store.lastExport, isNull);
    expect(find.text('Export cancelled, so no backup was made.'), findsOneWidget);
    expect(fake.saved.single.$2, contains('"app": "mucki-maedels"'));

    fake.outcome = SaveOutcome.saved;
    await tester.tap(find.text('Export backup'));
    await tester.pumpAndSettle();
    expect(store.lastExport, isNotNull);
    expect(find.text('Last backup: today (${store.lastExport!.day} ${[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ][store.lastExport!.month - 1]})'), findsOneWidget);
    expect(fake.saved.first.$1, matches(r'^mucki-maedels-backup-\d{4}-\d{2}-\d{2}\.json$'));
  });

  testWidgets('a plain download only counts after the user confirms the file is there', (tester) async {
    final (store, fake) = await pump(tester);
    fake.outcome = SaveOutcome.unconfirmed;

    await tester.tap(find.text('Export backup'));
    await tester.pumpAndSettle();
    expect(find.text('Did the file save?'), findsOneWidget);
    await tester.tap(find.text('No, or not sure'));
    await tester.pumpAndSettle();
    expect(store.lastExport, isNull);

    await tester.tap(find.text('Export backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Yes, it's saved"));
    await tester.pumpAndSettle();
    expect(store.lastExport, isNotNull);
  });

  testWidgets('import asks before replacing, and refuses foreign files', (tester) async {
    final (store, fake) = await pump(tester);
    final other = await _backupJson(oneRm: 123);

    fake.pickResult = 'not json';
    await tester.tap(find.text('Import backup'));
    await tester.pumpAndSettle();
    expect(find.textContaining('not a backup'), findsOneWidget);
    expect(store.settingsFor('b-squat-olympic-barbell').oneRmKg, 80);

    fake.pickResult = other;
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.tap(find.text('Import backup'));
    await tester.pumpAndSettle();
    expect(find.text('Replace your data?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(store.settingsFor('b-squat-olympic-barbell').oneRmKg, 80);

    await tester.tap(find.text('Import backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace my data'));
    await tester.pumpAndSettle();
    expect(store.settingsFor('b-squat-olympic-barbell').oneRmKg, 123);
  });

  testWidgets('in-app reminder: toast when a backup is due, only if switched on', (tester) async {
    final old = DateTime.now().subtract(const Duration(days: 8)).toIso8601String();
    await pump(tester, initial: {'backup_baseline_v1': old});
    expect(find.text('Time to back up your data.'), findsNothing); // not ticked yet
    expect(find.textContaining('Time for a new one!'), findsOneWidget); // but the card says so

    await tester.pumpWidget(const SizedBox());
    await pump(tester, initial: {'backup_baseline_v1': old, 'backup_remind_app_v1': true});
    expect(find.text('Time to back up your data.'), findsOneWidget);
    expect(find.text('Export now'), findsOneWidget);
  });

  testWidgets('no reminder while the last backup is recent', (tester) async {
    await pump(tester, initial: {
      'backup_baseline_v1': DateTime.now().subtract(const Duration(days: 30)).toIso8601String(),
      'backup_last_export_v1': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      'backup_remind_app_v1': true,
    });
    expect(find.text('Time to back up your data.'), findsNothing);
    expect(find.text('Last backup: 2 days ago', skipOffstage: false), findsNothing); // has the date after it
    expect(find.textContaining('Last backup: 2 days ago'), findsOneWidget);
  });

  testWidgets('notification reminder asks for permission and respects a refusal', (tester) async {
    final (store, fake) = await pump(tester);
    fake.permissionAfterAsk = 'denied';
    await tester.tap(find.text('Send me a notification every 7 days'));
    await tester.pumpAndSettle();
    expect(store.remindNotify, isFalse);
    expect(find.textContaining('blocked or were not allowed'), findsOneWidget);

    fake.permissionAfterAsk = 'granted';
    await tester.tap(find.text('Send me a notification every 7 days'));
    await tester.pumpAndSettle();
    expect(store.remindNotify, isTrue);
  });

  testWidgets('a due backup sends the notification once a day', (tester) async {
    final old = DateTime.now().subtract(const Duration(days: 9)).toIso8601String();
    // Permission already granted: the notification goes out on start.
    FakePlatform();
    final fake = FakePlatform()..permission = 'granted';
    platform = fake;
    SharedPreferences.setMockInitialValues({
      'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":80}}',
      'backup_baseline_v1': old,
      'backup_remind_notify_v1': true,
    });
    final store = await AppStore.load();
    await tester.pumpWidget(MuckiApp(store: store));
    await tester.pumpAndSettle();
    expect(fake.notifications, ['Time to back up your data']);
    expect(store.lastNotified, isNotNull);
  });
}

Future<String> _backupJson({required double oneRm}) async {
  SharedPreferences.setMockInitialValues({
    'exercise_settings_v1': '{"b-squat-olympic-barbell":{"oneRmKg":$oneRm,"baseKg":20}}',
  });
  return (await AppStore.load()).exportJson();
}
