/// How a backup file save ended.
enum SaveOutcome {
  /// The browser finished writing it (save dialog or share sheet completed).
  saved,

  /// The user closed the dialog.
  cancelled,

  /// A plain download was started. The browser does not say whether it was kept,
  /// so the app has to ask the user.
  unconfirmed,
}

enum InstallPlatform { ios, android, other }

/// The few browser features the backup needs. A fake replaces it in tests.
abstract class BackupPlatform {
  Future<SaveOutcome> saveBackup(String filename, String contents);

  /// The text of the file the user picked, or null if they cancelled.
  Future<String?> pickBackup();

  /// Asks the browser to keep our storage. true = promised, false = not promised,
  /// null = this browser cannot say.
  Future<bool?> requestPersistence();

  /// 'granted', 'denied', 'default' or 'unsupported'.
  String get notificationPermission;
  Future<String> requestNotificationPermission();
  Future<bool> notify(String title, String body);

  /// Hands the reminder settings to the service worker.
  Future<void> syncReminderState({
    required bool enabled,
    required DateTime? lastExport,
    required DateTime baseline,
    required DateTime? lastNotified,
  });

  /// Calls [callback] when a new version of the app is downloaded and waiting.
  void onUpdateReady(void Function() callback);

  /// Switches to that version. The page reloads.
  void applyUpdate();

  /// Opens a link (the mailto: link of the feedback) in the phone's own app.
  Future<void> openUrl(String url);

  /// Browser and device, as the browser reports it (for feedback).
  String get deviceInfo;

  /// True when the app runs from the home screen, false in a normal browser tab.
  bool get isInstalled;
  InstallPlatform get installPlatform;

  /// Chrome can open its own install prompt; Safari cannot.
  bool get canPromptInstall;

  /// Opens the browser's install prompt. true = the user accepted.
  Future<bool> promptInstall();

  /// Keeps the screen from switching off, where the browser can do that.
  void keepScreenOn(bool on);

  /// Calls [callback] whenever the app returns to the foreground.
  void onAppVisible(void Function() callback);
}
