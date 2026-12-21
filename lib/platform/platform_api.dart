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

  /// Opens a link (mailto: or https:) in the browser or the phone's own app.
  Future<void> openUrl(String url);

  /// Copies text to the clipboard. false = the browser refused.
  Future<bool> copyText(String text);

  /// Browser and device, as the browser reports it (for feedback).
  String get deviceInfo;

  /// Calls [callback] whenever the app returns to the foreground.
  void onAppVisible(void Function() callback);
}
