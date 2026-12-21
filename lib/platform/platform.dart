import 'platform_api.dart';
import 'platform_stub.dart' if (dart.library.js_interop) 'platform_web.dart' as impl;

export 'platform_api.dart';

/// The browser features in use. Tests replace this with a fake.
BackupPlatform platform = impl.createPlatform();
