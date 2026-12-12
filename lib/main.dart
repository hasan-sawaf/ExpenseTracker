import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_tracker/app.dart';
import 'package:expense_tracker/core/config/env_config.dart';
import 'package:expense_tracker/core/di/app_bindings.dart';
import 'package:expense_tracker/core/platform/app_version_service.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

const bool _forceLocalMemory = bool.fromEnvironment('USE_LOCAL_MEMORY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 0. Detect iOS major version once for native iOS 26/27+ Liquid Glass gating
  //    and read native app version string (`X.Y.Z`) without blocking startup.
  await Future.wait([
    PlatformLiquidGlass.initialize(),
    AppVersionService.initialize(),
  ]);

  // 1. Load environment configuration (API keys, project IDs, emulator settings) from `.env`
  await EnvConfig.load();

  // 2. Initialize Hive CE local storage (per-account AES-256 encrypted boxes)
  await Hive.initFlutter('expense_tracker_hive');

  final secureStorage = SecureStorageService();
  var useCloudBackend = false;

  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  final hasCloudConfig = (isAndroid && EnvConfig.hasAndroidFirebaseConfig) ||
      (isIos && EnvConfig.hasIosFirebaseConfig);

  if (hasCloudConfig && !_forceLocalMemory) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Disable Firestore's device-global persistence cache so strict per-account
      // encrypted Hive boxes + our outbox sync engine are the single offline source of truth.
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );

      if (EnvConfig.useFirebaseEmulator) {
        final configuredHost = EnvConfig.emulatorHost;
        final host = configuredHost == '127.0.0.1' && isAndroid
            ? '10.0.2.2'
            : configuredHost;
        await FirebaseAuth.instance.useAuthEmulator(
          host,
          EnvConfig.authEmulatorPort,
        );
      }

      // Preserve any already-authenticated session across restarts without
      // blocking startup on a network token refresh (which hangs on Wi-Fi with
      // no internet and freezes the native launch splash screen).
      final existingUser = FirebaseAuth.instance.currentUser;
      if (existingUser != null && !existingUser.isAnonymous) {
        try {
          await secureStorage.saveAuthSession(
            uid: existingUser.uid,
            email: existingUser.email,
          );
        } catch (_) {
          // Non-fatal local keystore warning.
        }
        unawaited(_refreshIdTokenInBackground(existingUser, secureStorage));
      }

      useCloudBackend = true;
    } catch (e) {
      debugPrint('Cloud backend init warning (using local private storage): $e');
    }
  }

  await initAppDependencies(
    useCloudBackend: useCloudBackend,
    secureStorage: secureStorage,
  );
  // Pre-warm application fonts (`Plus Jakarta Sans` & `Cairo`) before the first
  // screen (Login / Overview) renders so labels & titles never flash system font.
  await AppTheme.preloadFonts();
  runApp(const MoneyTrackerApp());
}

Future<void> _refreshIdTokenInBackground(
  User user,
  SecureStorageService secureStorage,
) async {
  try {
    final token = await user.getIdToken().timeout(const Duration(seconds: 6));
    if (token != null && token.isNotEmpty) {
      await secureStorage.saveAuthSession(
        uid: user.uid,
        idToken: token,
        email: user.email,
      );
    }
  } catch (_) {
    // Offline or dead-Wi-Fi startup is valid; token refreshes automatically when online.
  }
}
