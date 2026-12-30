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
  bool installed = true;
  InstallPlatform installKind = InstallPlatform.other;
  bool canPrompt = false;
  bool promptAccepted = true;
  int prompts = 0;

  @override
  bool get isInstalled => installed;
  @override
  InstallPlatform get installPlatform => installKind;
  @override
  bool get canPromptInstall => canPrompt;
  @override
  Future<bool> promptInstall() async {
    prompts++;
    return promptAccepted;
  }

  final opened = <String>[];

  @override
  Future<void> openUrl(String url) async => opened.add(url);

  @override
  String get deviceInfo => 'TestBrowser/1.0';
  bool screenOn = false;

  @override
  void keepScreenOn(bool on) => screenOn = on;
  @override
  void onAppVisible(void Function() callback) {}
  void Function()? updateReady;
  int updatesApplied = 0;
  @override
  void onUpdateReady(void Function() callback) => updateReady = callback;
  @override
  void applyUpdate() => updatesApplied++;
}
