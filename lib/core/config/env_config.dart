import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Typed accessor for environment configuration loaded from `.env`.
///
/// All API keys, project identifiers, and service endpoints live in `.env`
/// (gitignored) instead of being hardcoded in Dart source files.
abstract final class EnvConfig {
  static bool _loaded = false;

  /// Loads `.env` safely at startup (non-fatal if absent during tests).
  static Future<void> load({String fileName = '.env'}) async {
    if (_loaded) return;
    try {
      await dotenv.load(fileName: fileName);
      _loaded = true;
    } catch (_) {
      _loaded = false;
    }
  }

  static String _read(String key, {String fallback = ''}) {
    if (!_loaded) return fallback;
    return dotenv.maybeGet(key)?.trim() ?? fallback;
  }

  static String get firebaseProjectId => _read('FIREBASE_PROJECT_ID');
  static String get firebaseMessagingSenderId =>
      _read('FIREBASE_MESSAGING_SENDER_ID');
  static String get firebaseStorageBucket => _read('FIREBASE_STORAGE_BUCKET');

  static String get firebaseAndroidApiKey => _read('FIREBASE_ANDROID_API_KEY');
  static String get firebaseAndroidAppId => _read('FIREBASE_ANDROID_APP_ID');

  static String get firebaseIosApiKey => _read('FIREBASE_IOS_API_KEY');
  static String get firebaseIosAppId => _read('FIREBASE_IOS_APP_ID');
  static String get firebaseIosBundleId =>
      _read('FIREBASE_IOS_BUNDLE_ID', fallback: 'com.expensetracker.expenseTracker');

  static String get googleServerClientId => _read('GOOGLE_SERVER_CLIENT_ID');
  static String get googleIosClientId => _read('GOOGLE_IOS_CLIENT_ID');

  static String get dataConnectLocation =>
      _read('DATACONNECT_LOCATION', fallback: 'us-central1');
  static String get dataConnectServiceId =>
      _read('DATACONNECT_SERVICE_ID', fallback: 'expense-tracker-service');
  static String get dataConnectConnectorId =>
      _read('DATACONNECT_CONNECTOR_ID', fallback: 'expense-tracker');

  static bool get useFirebaseEmulator {
    const fromDefine = bool.fromEnvironment('USE_FIREBASE_EMULATOR');
    if (fromDefine) return true;
    return _read('USE_FIREBASE_EMULATOR', fallback: 'false').toLowerCase() ==
        'true';
  }

  static String get emulatorHost {
    const fromDefine = String.fromEnvironment('EMULATOR_HOST');
    if (fromDefine.isNotEmpty) return fromDefine;
    return _read('EMULATOR_HOST', fallback: '127.0.0.1');
  }

  static int get authEmulatorPort =>
      int.tryParse(_read('AUTH_EMULATOR_PORT', fallback: '9099')) ?? 9099;

  static int get dataConnectEmulatorPort =>
      int.tryParse(_read('DATACONNECT_EMULATOR_PORT', fallback: '9399')) ??
      9399;

  static bool get hasAndroidFirebaseConfig =>
      firebaseProjectId.isNotEmpty &&
      firebaseAndroidApiKey.isNotEmpty &&
      firebaseAndroidAppId.isNotEmpty;

  static bool get hasIosFirebaseConfig =>
      firebaseProjectId.isNotEmpty &&
      firebaseIosApiKey.isNotEmpty &&
      firebaseIosAppId.isNotEmpty;
}
