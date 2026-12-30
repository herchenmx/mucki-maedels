import 'platform_api.dart';

/// Used in tests and on non-web builds: nothing can be saved or notified.
BackupPlatform createPlatform() => StubPlatform();

class StubPlatform implements BackupPlatform {
  @override
  Future<SaveOutcome> saveBackup(String filename, String contents) async => SaveOutcome.cancelled;
  @override
  Future<String?> pickBackup() async => null;
  @override
  Future<bool?> requestPersistence() async => null;
  @override
  String get notificationPermission => 'unsupported';
  @override
  Future<String> requestNotificationPermission() async => 'unsupported';
  @override
  Future<bool> notify(String title, String body) async => false;
  @override
  Future<void> syncReminderState({
    required bool enabled,
    required DateTime? lastExport,
    required DateTime baseline,
    required DateTime? lastNotified,
  }) async {}
  @override
  Future<void> openUrl(String url) async {}
  @override
  String get deviceInfo => 'unknown';
  @override
  bool get isInstalled => true;
  @override
  InstallPlatform get installPlatform => InstallPlatform.other;
  @override
  bool get canPromptInstall => false;
  @override
  Future<bool> promptInstall() async => false;
  @override
  void keepScreenOn(bool on) {}
  @override
  void onAppVisible(void Function() callback) {}
  @override
  void onUpdateReady(void Function() callback) {}
  @override
  void applyUpdate() {}
}
