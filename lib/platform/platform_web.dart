import 'dart:js_interop';

import 'platform_api.dart';

BackupPlatform createPlatform() => WebPlatform();

@JS('muckiBackup')
external _Bridge? get _bridge;

extension type _Bridge._(JSObject _) implements JSObject {
  external JSPromise<JSString> save(String filename, String text);
  external JSPromise<JSString?> pick();
  external JSPromise<JSBoolean?> persist();
  external String notifPermission();
  external JSPromise<JSString> requestNotif();
  external JSPromise<JSBoolean> notify(String title, String body);
  external JSPromise<JSAny?> syncState(bool enabled, double? lastExport, double baseline, double? lastNotified);
  external void onVisible(JSFunction callback);
  external void open(String url);
  external JSPromise<JSBoolean> copy(String text);
  external String device();
}

class WebPlatform implements BackupPlatform {
  @override
  Future<SaveOutcome> saveBackup(String filename, String contents) async {
    final b = _bridge;
    if (b == null) return SaveOutcome.cancelled;
    final r = (await b.save(filename, contents).toDart).toDart;
    return switch (r) {
      'saved' => SaveOutcome.saved,
      'unconfirmed' => SaveOutcome.unconfirmed,
      _ => SaveOutcome.cancelled,
    };
  }

  @override
  Future<String?> pickBackup() async => (await _bridge?.pick().toDart)?.toDart;

  @override
  Future<bool?> requestPersistence() async => (await _bridge?.persist().toDart)?.toDart;

  @override
  String get notificationPermission => _bridge?.notifPermission() ?? 'unsupported';

  @override
  Future<String> requestNotificationPermission() async =>
      (await _bridge?.requestNotif().toDart)?.toDart ?? 'unsupported';

  @override
  Future<bool> notify(String title, String body) async => (await _bridge?.notify(title, body).toDart)?.toDart ?? false;

  @override
  Future<void> syncReminderState({
    required bool enabled,
    required DateTime? lastExport,
    required DateTime baseline,
    required DateTime? lastNotified,
  }) async {
    await _bridge
        ?.syncState(
          enabled,
          lastExport?.millisecondsSinceEpoch.toDouble(),
          baseline.millisecondsSinceEpoch.toDouble(),
          lastNotified?.millisecondsSinceEpoch.toDouble(),
        )
        .toDart;
  }

  @override
  Future<void> openUrl(String url) async => _bridge?.open(url);

  @override
  Future<bool> copyText(String text) async => (await _bridge?.copy(text).toDart)?.toDart ?? false;

  @override
  String get deviceInfo => _bridge?.device() ?? 'unknown';

  @override
  void onAppVisible(void Function() callback) => _bridge?.onVisible(callback.toJS);
}
