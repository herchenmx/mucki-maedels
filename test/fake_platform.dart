import 'package:mucki_maedels/platform/platform.dart';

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
  final opened = <String>[];
  String? copied;
  bool copyWorks = true;

  @override
  Future<void> openUrl(String url) async => opened.add(url);
  @override
  Future<bool> copyText(String text) async {
    if (copyWorks) copied = text;
    return copyWorks;
  }

  @override
  String get deviceInfo => 'TestBrowser/1.0';
  @override
  void onAppVisible(void Function() callback) {}
}
