import 'package:expense_tracker/app.dart';
import 'package:expense_tracker/core/config/env_config.dart';
import 'package:expense_tracker/core/di/app_bindings.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/dataconnect_generated/expense_tracker.dart'
    as dc;
import 'package:expense_tracker/firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

const bool _forceLocalMemory = bool.fromEnvironment('USE_LOCAL_MEMORY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Load environment variables (API keys, project IDs, emulator settings) from `.env`
  await EnvConfig.load();

  final secureStorage = SecureStorageService();
  var useDataConnect = false;

  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  final hasFirebaseConfig = (isAndroid && EnvConfig.hasAndroidFirebaseConfig) ||
      (isIos && EnvConfig.hasIosFirebaseConfig);

  if (hasFirebaseConfig && !_forceLocalMemory) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      if (EnvConfig.useFirebaseEmulator) {
        final configuredHost = EnvConfig.emulatorHost;
        final host =
            configuredHost == '127.0.0.1' && isAndroid ? '10.0.2.2' : configuredHost;
        await FirebaseAuth.instance.useAuthEmulator(
          host,
          EnvConfig.authEmulatorPort,
        );
        dc.ExpenseTrackerConnector.instance.dataConnect.useDataConnectEmulator(
          host,
          EnvConfig.dataConnectEmulatorPort,
        );
      }

      // Ensure an authenticated Firebase Auth session (Anonymous by default)
      // and store sensitive session tokens in hardware-backed SecureStorage.
      User? user = FirebaseAuth.instance.currentUser;
      user ??= (await FirebaseAuth.instance.signInAnonymously()).user;

      if (user != null) {
        final token = await user.getIdToken();
        await secureStorage.saveAuthSession(
          uid: user.uid,
          idToken: token,
          email: user.email,
        );
      }

      useDataConnect = true;
    } catch (e) {
      debugPrint(
        'Firebase init/auth warning (falling back to local memory): $e',
      );
    }
  }

  await initAppDependencies(
    useFirebaseDataConnect: useDataConnect,
    secureStorage: secureStorage,
  );
  runApp(const MoneyTrackerApp());
}
