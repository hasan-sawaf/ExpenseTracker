import 'dart:async';
import 'dart:convert';

import 'package:expense_tracker/core/config/env_config.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/security/auth_hash.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/features/auth/domain/entities/app_user.dart';
import 'package:expense_tracker/features/auth/presentation/utils/auth_error_mapper.dart';
import 'package:expense_tracker/features/transactions/data/datasources/firestore_transaction_datasource.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Manages real Email/Password & Google authentication, strict provider
/// separation (Email vs Google), persistent user sessions, complete account
/// deletion & permanent deleted-email lockout, and encrypted session storage.
class FirebaseAuthService {
  FirebaseAuthService({
    required this.secureStorage,
    required this.prefs,
    this.firestoreDataSource,
    this.uuid = const Uuid(),
    @visibleForTesting this.testGoogleAccountPicker,
  });

  final SecureStorageService secureStorage;
  final SharedPreferences prefs;
  final FirestoreTransactionDataSource? firestoreDataSource;
  final Uuid uuid;

  /// Optional test hook used exclusively in headless unit tests to simulate
  /// interactive Google account selection without touching native Google SDKs.
  @visibleForTesting
  final Future<({String email, String displayName})?> Function()?
      testGoogleAccountPicker;

  bool _googleInitialized = false;

  final StreamController<AppUser?> _localAuthController =
      StreamController<AppUser?>.broadcast();

  bool get isCloudAuthReady => Firebase.apps.isNotEmpty;

  FirebaseAuth? get _auth => isCloudAuthReady ? FirebaseAuth.instance : null;

  AppUser? get currentUser {
    final auth = _auth;
    if (auth != null) {
      return _mapCloudUser(auth.currentUser);
    }
    return _readLocalCurrentUser();
  }

  Stream<AppUser?> authStateChanges() {
    final auth = _auth;
    if (auth != null) {
      return auth.userChanges().map(_mapCloudUser);
    }
    return _localAuthController.stream;
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final iosClientId = EnvConfig.googleIosClientId;
    final serverClientId = EnvConfig.googleServerClientId;
    await GoogleSignIn.instance.initialize(
      clientId: isIos && iosClientId.isNotEmpty ? iosClientId : null,
      serverClientId: serverClientId.isNotEmpty ? serverClientId : null,
    );
    _googleInitialized = true;
  }

  Future<void> syncSecureSession(AppUser? user) async {
    if (user == null) {
      await secureStorage.clearAuthSession();
      return;
    }
    try {
      String? token;
      final cloudUser = _auth?.currentUser;
      if (cloudUser != null && !cloudUser.isAnonymous) {
        try {
          token = await cloudUser
              .getIdToken()
              .timeout(const Duration(seconds: 6));
        } catch (_) {
          // Non-fatal if token refresh fails or times out on dead Wi-Fi.
        }
      }
      await secureStorage.saveAuthSession(
        uid: user.uid,
        idToken: token,
        email: user.email,
      );
    } catch (_) {
      // Non-fatal if token refresh fails offline.
    }
  }

  /// Ensures an already-signed-in user (restored from cold start) has their
  /// active provider registered in both local and cloud policy directories.
  Future<void> ensurePolicyRecordedForUser(AppUser user) async {
    if (user.email.trim().isEmpty || user.uid.trim().isEmpty) return;
    await _recordActiveAuthPolicy(
      email: user.email,
      uid: user.uid,
      method: user.signInMethod,
      syncCloud: user.isCloudAccount,
    );
  }

  // ---------------------------------------------------------------------------
  // Strict Provider Exclusivity & Deleted-Account Policy Enforcement
  // ---------------------------------------------------------------------------

  Future<void> _enforceEmailPolicy({
    required String email,
    required AuthSignInMethod intendedMethod,
    bool checkCloud = true,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return;
    final emailHash = hashNormalizedEmail(normalized);

    // 1. Keychain/KeyStore deleted-account tombstone check
    final deletedHashes = await secureStorage.readDeletedAccountHashes();
    if (deletedHashes.contains(emailHash)) {
      throw const AppAuthException(AuthErrorCode.accountDeleted);
    }

    // 2. Local persistent policy directory check
    final registry = _readAuthPolicyRegistry();
    final localEntry = registry[emailHash];
    if (localEntry != null) {
      if (localEntry['status'] == 'deleted') {
        throw const AppAuthException(AuthErrorCode.accountDeleted);
      }
      final existingProvider = localEntry['provider'] as String?;
      if (existingProvider != null &&
          existingProvider.isNotEmpty &&
          existingProvider != intendedMethod.value) {
        throw AppAuthException(
          existingProvider == AuthSignInMethod.google.value
              ? AuthErrorCode.useGoogleSignInInstead
              : AuthErrorCode.useEmailSignInInstead,
        );
      }
    }

    // 3. Cloud auth directory check (gracefully skipped offline or if rules deny)
    if (checkCloud && firestoreDataSource != null) {
      final cloudEntry = await firestoreDataSource!.fetchAuthPolicy(emailHash);
      if (cloudEntry != null) {
        if (cloudEntry.status == 'deleted') {
          await _saveAuthPolicyLocally(
            emailHash: emailHash,
            provider: cloudEntry.provider,
            status: 'deleted',
            uid: cloudEntry.ownerUid,
          );
          await secureStorage.addDeletedAccountHash(emailHash);
          throw const AppAuthException(AuthErrorCode.accountDeleted);
        }
        if (cloudEntry.provider != intendedMethod.value) {
          await _saveAuthPolicyLocally(
            emailHash: emailHash,
            provider: cloudEntry.provider,
            status: cloudEntry.status,
            uid: cloudEntry.ownerUid,
          );
          throw AppAuthException(
            cloudEntry.provider == AuthSignInMethod.google.value
                ? AuthErrorCode.useGoogleSignInInstead
                : AuthErrorCode.useEmailSignInInstead,
          );
        }
      }
    }
  }

  Future<void> _recordActiveAuthPolicy({
    required String email,
    required String uid,
    required AuthSignInMethod method,
    bool syncCloud = true,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || uid.isEmpty) return;
    final emailHash = hashNormalizedEmail(normalized);
    await _saveUidProvider(uid, method);
    await _saveAuthPolicyLocally(
      emailHash: emailHash,
      provider: method.value,
      status: 'active',
      uid: uid,
    );
    if (syncCloud && firestoreDataSource != null) {
      unawaited(
        firestoreDataSource!.tryRegisterActiveAuthPolicy(
          emailHash: emailHash,
          provider: method.value,
          uid: uid,
        ),
      );
    }
  }

  Future<AppUser> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final auth = _auth;

    await _enforceEmailPolicy(
      email: normalizedEmail,
      intendedMethod: AuthSignInMethod.emailPassword,
      checkCloud: auth != null,
    );

    if (auth != null) {
      try {
        final cred = await auth.signInWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        );
        final rawUser = cred.user;
        if (rawUser == null) {
          throw const AppAuthException(AuthErrorCode.unknown);
        }

        // Re-check policy after auth in case directory requires authentication or
        // this Firebase Auth user previously signed in with Google.
        final emailHash = hashNormalizedEmail(normalizedEmail);
        final hasGoogleProvider = rawUser.providerData
            .any((info) => info.providerId == GoogleAuthProvider.PROVIDER_ID);

        if (firestoreDataSource != null) {
          final cloudEntry =
              await firestoreDataSource!.fetchAuthPolicy(emailHash);
          if (cloudEntry?.status == 'deleted') {
            await _saveAuthPolicyLocally(
              emailHash: emailHash,
              provider: cloudEntry!.provider,
              status: 'deleted',
              uid: rawUser.uid,
            );
            await secureStorage.addDeletedAccountHash(emailHash);
            try {
              await rawUser.delete();
            } catch (_) {}
            await auth.signOut();
            throw const AppAuthException(AuthErrorCode.accountDeleted);
          }
          if (cloudEntry?.provider == AuthSignInMethod.google.value) {
            await _saveAuthPolicyLocally(
              emailHash: emailHash,
              provider: AuthSignInMethod.google.value,
              status: 'active',
              uid: rawUser.uid,
            );
            await auth.signOut();
            throw const AppAuthException(AuthErrorCode.useGoogleSignInInstead);
          }
        }

        if (hasGoogleProvider) {
          await _saveAuthPolicyLocally(
            emailHash: emailHash,
            provider: AuthSignInMethod.google.value,
            status: 'active',
            uid: rawUser.uid,
          );
          await auth.signOut();
          throw const AppAuthException(AuthErrorCode.useGoogleSignInInstead);
        }

        await _recordActiveAuthPolicy(
          email: rawUser.email ?? normalizedEmail,
          uid: rawUser.uid,
          method: AuthSignInMethod.emailPassword,
        );
        final mapped = AppUser(
          uid: rawUser.uid,
          email: rawUser.email ?? normalizedEmail,
          displayName: rawUser.displayName ?? '',
          isCloudAccount: true,
          signInMethod: AuthSignInMethod.emailPassword,
        );
        await syncSecureSession(mapped);
        return mapped;
      } on FirebaseAuthException catch (e) {
        throw AppAuthException(
          AuthErrorMapper.fromCode(e.code, rawMessage: e.message),
        );
      } catch (e) {
        if (e is AppAuthException) rethrow;
        throw AppAuthException(
          AuthErrorMapper.fromCode(null, rawMessage: e.toString()),
        );
      }
    }

    // Local persistent multi-account fallback (desktop / offline / test preview)
    final accounts = _readLocalAccounts();
    final record = accounts[normalizedEmail];
    if (record == null) {
      throw const AppAuthException(AuthErrorCode.wrongCredentials);
    }
    if (record['provider'] == AuthSignInMethod.google.value) {
      throw const AppAuthException(AuthErrorCode.useGoogleSignInInstead);
    }
    final expectedHash = _localPasswordDigest(
      normalizedEmail,
      password,
      record['salt'] as String,
    );
    if (expectedHash != record['passwordHash']) {
      throw const AppAuthException(AuthErrorCode.wrongCredentials);
    }

    final uid = record['uid'] as String;
    await _recordActiveAuthPolicy(
      email: normalizedEmail,
      uid: uid,
      method: AuthSignInMethod.emailPassword,
      syncCloud: false,
    );
    final user = AppUser(
      uid: uid,
      email: normalizedEmail,
      displayName: (record['displayName'] as String?) ?? '',
      isCloudAccount: false,
      signInMethod: AuthSignInMethod.emailPassword,
    );
    await _persistLocalCurrentUser(user);
    await syncSecureSession(user);
    _localAuthController.add(user);
    return user;
  }

  Future<AppUser> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null && testGoogleAccountPicker != null) {
      return _signInWithLocalGooglePicker();
    }
    if (auth == null) {
      throw const AppAuthException(AuthErrorCode.googleNotConfigured);
    }

    try {
      await _ensureGoogleInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AppAuthException(AuthErrorCode.googleNotConfigured);
      }

      final googleAccount = await GoogleSignIn.instance.authenticate();
      final normalizedEmail = googleAccount.email.trim().toLowerCase();

      // Enforce provider isolation & deleted lock BEFORE touching Firebase Auth,
      // preventing Firebase from auto-linking or overwriting Email accounts!
      try {
        await _enforceEmailPolicy(
          email: normalizedEmail,
          intendedMethod: AuthSignInMethod.google,
          checkCloud: true,
        );
      } on AppAuthException {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
        rethrow;
      }

      final idToken = googleAccount.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AppAuthException(AuthErrorCode.googleNotConfigured);
      }

      String? accessToken;
      try {
        final authz = await googleAccount.authorizationClient
            .authorizationForScopes(const ['email']);
        accessToken = authz?.accessToken;
      } catch (_) {
        // Optional when idToken is present.
      }

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );
      final userCred = await auth.signInWithCredential(credential);
      final rawUser = userCred.user;
      if (rawUser == null) {
        throw const AppAuthException(AuthErrorCode.unknown);
      }

      final emailHash = hashNormalizedEmail(normalizedEmail);
      final hasPasswordProvider = rawUser.providerData
          .any((info) => info.providerId == EmailAuthProvider.PROVIDER_ID);

      if (firestoreDataSource != null) {
        final cloudEntry =
            await firestoreDataSource!.fetchAuthPolicy(emailHash);
        if (cloudEntry?.status == 'deleted') {
          await _saveAuthPolicyLocally(
            emailHash: emailHash,
            provider: cloudEntry!.provider,
            status: 'deleted',
            uid: rawUser.uid,
          );
          await secureStorage.addDeletedAccountHash(emailHash);
          try {
            await rawUser.delete();
          } catch (_) {}
          try {
            await GoogleSignIn.instance.signOut();
          } catch (_) {}
          await auth.signOut();
          throw const AppAuthException(AuthErrorCode.accountDeleted);
        }
        if (cloudEntry?.provider == AuthSignInMethod.emailPassword.value) {
          await _saveAuthPolicyLocally(
            emailHash: emailHash,
            provider: AuthSignInMethod.emailPassword.value,
            status: 'active',
            uid: rawUser.uid,
          );
          try {
            await GoogleSignIn.instance.signOut();
          } catch (_) {}
          await auth.signOut();
          throw const AppAuthException(AuthErrorCode.useEmailSignInInstead);
        }
      }

      if (hasPasswordProvider) {
        await _saveAuthPolicyLocally(
          emailHash: emailHash,
          provider: AuthSignInMethod.emailPassword.value,
          status: 'active',
          uid: rawUser.uid,
        );
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
        await auth.signOut();
        throw const AppAuthException(AuthErrorCode.useEmailSignInInstead);
      }

      final resolvedEmail = rawUser.email ?? googleAccount.email;
      await _recordActiveAuthPolicy(
        email: resolvedEmail,
        uid: rawUser.uid,
        method: AuthSignInMethod.google,
      );

      final mapped = AppUser(
        uid: rawUser.uid,
        email: resolvedEmail,
        displayName: (rawUser.displayName?.trim().isNotEmpty ?? false)
            ? rawUser.displayName!.trim()
            : (googleAccount.displayName ?? ''),
        isCloudAccount: true,
        signInMethod: AuthSignInMethod.google,
      );
      await syncSecureSession(mapped);
      return mapped;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw const AppAuthException(AuthErrorCode.googleCanceled);
      }
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        throw const AppAuthException(AuthErrorCode.googleNotConfigured);
      }
      throw const AppAuthException(AuthErrorCode.unknown);
    } on FirebaseAuthException catch (e) {
      throw AppAuthException(
        AuthErrorMapper.fromCode(e.code, rawMessage: e.message),
      );
    } catch (e) {
      if (e is AppAuthException) rethrow;
      throw AppAuthException(
        AuthErrorMapper.fromCode(null, rawMessage: e.toString()),
      );
    }
  }

  Future<AppUser> _signInWithLocalGooglePicker() async {
    final picked = await testGoogleAccountPicker!();
    if (picked == null) {
      throw const AppAuthException(AuthErrorCode.googleCanceled);
    }
    final normalizedEmail = picked.email.trim().toLowerCase();
    await _enforceEmailPolicy(
      email: normalizedEmail,
      intendedMethod: AuthSignInMethod.google,
      checkCloud: false,
    );

    final accounts = _readLocalAccounts();
    final existing = accounts[normalizedEmail];
    if (existing != null &&
        existing['provider'] != AuthSignInMethod.google.value) {
      throw const AppAuthException(AuthErrorCode.useEmailSignInInstead);
    }

    final uid = (existing?['uid'] as String?) ?? 'local_google_${uuid.v4()}';
    if (existing == null) {
      accounts[normalizedEmail] = {
        'uid': uid,
        'email': normalizedEmail,
        'displayName': picked.displayName.trim(),
        'provider': AuthSignInMethod.google.value,
      };
      await prefs.setString(
        AppConstants.prefLocalAuthAccountsKey,
        jsonEncode(accounts),
      );
    }

    await _recordActiveAuthPolicy(
      email: normalizedEmail,
      uid: uid,
      method: AuthSignInMethod.google,
      syncCloud: false,
    );

    final user = AppUser(
      uid: uid,
      email: normalizedEmail,
      displayName: (existing?['displayName'] as String?) ??
          picked.displayName.trim(),
      isCloudAccount: false,
      signInMethod: AuthSignInMethod.google,
    );
    await _persistLocalCurrentUser(user);
    await syncSecureSession(user);
    _localAuthController.add(user);
    return user;
  }

  Future<AppUser> registerWithEmailPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final trimmedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final auth = _auth;

    await _enforceEmailPolicy(
      email: normalizedEmail,
      intendedMethod: AuthSignInMethod.emailPassword,
      checkCloud: auth != null,
    );

    if (auth != null) {
      try {
        final cred = await auth.createUserWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        );
        final rawUser = cred.user;
        if (rawUser == null) {
          throw const AppAuthException(AuthErrorCode.unknown);
        }
        if (trimmedName.isNotEmpty) {
          await rawUser.updateDisplayName(trimmedName);
          await rawUser.reload();
        }
        final refreshed = auth.currentUser ?? rawUser;
        final resolvedEmail = refreshed.email ?? normalizedEmail;
        await _recordActiveAuthPolicy(
          email: resolvedEmail,
          uid: refreshed.uid,
          method: AuthSignInMethod.emailPassword,
        );

        final mapped = AppUser(
          uid: refreshed.uid,
          email: resolvedEmail,
          displayName: trimmedName.isNotEmpty
              ? trimmedName
              : (refreshed.displayName ?? ''),
          isCloudAccount: true,
          signInMethod: AuthSignInMethod.emailPassword,
        );
        await syncSecureSession(mapped);
        return mapped;
      } on FirebaseAuthException catch (e) {
        throw AppAuthException(
          AuthErrorMapper.fromCode(e.code, rawMessage: e.message),
        );
      } catch (e) {
        if (e is AppAuthException) rethrow;
        throw AppAuthException(
          AuthErrorMapper.fromCode(null, rawMessage: e.toString()),
        );
      }
    }

    // Local persistent multi-account fallback
    if (password.length < 6) {
      throw const AppAuthException(AuthErrorCode.weakPassword);
    }
    final accounts = _readLocalAccounts();
    final existing = accounts[normalizedEmail];
    if (existing != null) {
      if (existing['provider'] == AuthSignInMethod.google.value) {
        throw const AppAuthException(AuthErrorCode.useGoogleSignInInstead);
      }
      throw const AppAuthException(AuthErrorCode.emailAlreadyInUse);
    }

    final uid = 'local_${uuid.v4()}';
    final salt = uuid.v4();
    accounts[normalizedEmail] = {
      'uid': uid,
      'email': normalizedEmail,
      'displayName': trimmedName,
      'provider': AuthSignInMethod.emailPassword.value,
      'salt': salt,
      'passwordHash': _localPasswordDigest(normalizedEmail, password, salt),
    };
    await prefs.setString(
      AppConstants.prefLocalAuthAccountsKey,
      jsonEncode(accounts),
    );

    await _recordActiveAuthPolicy(
      email: normalizedEmail,
      uid: uid,
      method: AuthSignInMethod.emailPassword,
      syncCloud: false,
    );

    final user = AppUser(
      uid: uid,
      email: normalizedEmail,
      displayName: trimmedName,
      isCloudAccount: false,
      signInMethod: AuthSignInMethod.emailPassword,
    );
    await _persistLocalCurrentUser(user);
    await syncSecureSession(user);
    _localAuthController.add(user);
    return user;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    final auth = _auth;

    await _enforceEmailPolicy(
      email: normalizedEmail,
      intendedMethod: AuthSignInMethod.emailPassword,
      checkCloud: auth != null,
    );

    if (auth != null) {
      try {
        await auth.sendPasswordResetEmail(email: normalizedEmail);
        return;
      } on FirebaseAuthException catch (e) {
        throw AppAuthException(
          AuthErrorMapper.fromCode(e.code, rawMessage: e.message),
        );
      } catch (e) {
        throw AppAuthException(
          AuthErrorMapper.fromCode(null, rawMessage: e.toString()),
        );
      }
    }

    if (!normalizedEmail.contains('@')) {
      throw const AppAuthException(AuthErrorCode.invalidEmail);
    }
  }

  /// Returns `true` if deleting the active cloud Firebase Auth user is likely
  /// to require fresh re-authentication (> 4 minutes since last sign-in).
  bool needsRecentReauthForDelete() {
    final cloudUser = _auth?.currentUser;
    if (cloudUser == null) return false;
    final lastSignIn = cloudUser.metadata.lastSignInTime;
    if (lastSignIn == null) return true;
    return DateTime.now().toUtc().difference(lastSignIn.toUtc()) >
        const Duration(minutes: 4);
  }

  Future<void> reauthenticateWithPassword({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    final normalizedEmail = email.trim().toLowerCase();
    if (auth != null) {
      final cloudUser = auth.currentUser;
      if (cloudUser == null || (cloudUser.email ?? '').isEmpty) {
        throw const AppAuthException(AuthErrorCode.wrongCredentials);
      }
      try {
        final cred = EmailAuthProvider.credential(
          email: cloudUser.email!,
          password: password,
        );
        await cloudUser.reauthenticateWithCredential(cred);
        return;
      } on FirebaseAuthException catch (e) {
        throw AppAuthException(
          AuthErrorMapper.fromCode(e.code, rawMessage: e.message),
        );
      }
    }

    final accounts = _readLocalAccounts();
    final record = accounts[normalizedEmail];
    if (record == null) {
      throw const AppAuthException(AuthErrorCode.wrongCredentials);
    }
    final expectedHash = _localPasswordDigest(
      normalizedEmail,
      password,
      record['salt'] as String,
    );
    if (expectedHash != record['passwordHash']) {
      throw const AppAuthException(AuthErrorCode.wrongCredentials);
    }
  }

  Future<void> reauthenticateWithGoogle() async {
    final auth = _auth;
    if (auth == null) return;
    final cloudUser = auth.currentUser;
    if (cloudUser == null) {
      throw const AppAuthException(AuthErrorCode.recentLoginRequired);
    }

    try {
      await _ensureGoogleInitialized();
      final googleAccount = await GoogleSignIn.instance.authenticate();
      final currentEmail = (cloudUser.email ?? '').trim().toLowerCase();
      if (currentEmail.isNotEmpty &&
          googleAccount.email.trim().toLowerCase() != currentEmail) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
        throw const AppAuthException(AuthErrorCode.wrongCredentials);
      }
      final idToken = googleAccount.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AppAuthException(AuthErrorCode.googleNotConfigured);
      }
      String? accessToken;
      try {
        final authz = await googleAccount.authorizationClient
            .authorizationForScopes(const ['email']);
        accessToken = authz?.accessToken;
      } catch (_) {}

      final cred = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );
      await cloudUser.reauthenticateWithCredential(cred);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw const AppAuthException(AuthErrorCode.googleCanceled);
      }
      throw const AppAuthException(AuthErrorCode.unknown);
    } on FirebaseAuthException catch (e) {
      throw AppAuthException(
        AuthErrorMapper.fromCode(e.code, rawMessage: e.message),
      );
    }
  }

  /// Permanently wipes all user data and locks this account's email/Google
  /// identity from signing in again.
  Future<void> deleteCurrentAccount({
    required AppUser targetUser,
    required Future<void> Function(String uid) onWipeLocalData,
  }) async {
    final uid = targetUser.uid.trim();
    final normalizedEmail = targetUser.email.trim().toLowerCase();
    final emailHash =
        normalizedEmail.isNotEmpty ? hashNormalizedEmail(normalizedEmail) : '';
    final auth = _auth;

    // 1. Lock the deleted account tombstone BEFORE erasing cloud/auth records.
    if (emailHash.isNotEmpty) {
      await secureStorage.addDeletedAccountHash(emailHash);
      await _saveAuthPolicyLocally(
        emailHash: emailHash,
        provider: targetUser.signInMethod.value,
        status: 'deleted',
        uid: uid,
      );
      if (auth != null && firestoreDataSource != null) {
        await firestoreDataSource!.tryMarkAuthPolicyDeleted(
          emailHash: emailHash,
          provider: targetUser.signInMethod.value,
          uid: uid,
        );
      }
    }

    // 2. Wipe remote Firestore transactions & profile document while still signed in.
    if (auth != null && firestoreDataSource != null && uid.isNotEmpty) {
      await firestoreDataSource!.deleteAllUserData(uid);
    }

    // 3. Wipe all local Hive boxes, encryption keys, controllers, and prefs.
    await onWipeLocalData(uid);
    if (normalizedEmail.isNotEmpty) {
      final accounts = _readLocalAccounts();
      if (accounts.remove(normalizedEmail) != null) {
        await prefs.setString(
          AppConstants.prefLocalAuthAccountsKey,
          jsonEncode(accounts),
        );
      }
    }
    await _removeUidProvider(uid);

    // 4. Delete cloud Auth user, disconnect Google Sign-In, and clear session.
    if (auth != null) {
      final cloudUser = auth.currentUser;
      if (cloudUser != null) {
        try {
          await cloudUser.delete();
        } on FirebaseAuthException catch (e) {
          if (e.code != 'requires-recent-login') {
            debugPrint('Cloud auth user delete warning [${e.code}]: ${e.message}');
          }
        } catch (_) {}
      }
      if (_googleInitialized) {
        try {
          await GoogleSignIn.instance.disconnect();
        } catch (_) {}
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
      }
      await secureStorage.clearAuthSession();
      try {
        await auth.signOut();
      } catch (_) {}
      return;
    }

    await secureStorage.clearAuthSession();
    await prefs.remove(AppConstants.prefLocalCurrentUserKey);
    _localAuthController.add(null);
  }

  /// Signs out cleanly from both cloud auth and Google Sign-In and clears secure tokens.
  Future<void> signOut({String? uid}) async {
    await secureStorage.clearAuthSession();
    final targetUid = uid?.trim();
    if (targetUid != null && targetUid.isNotEmpty) {
      await _removeUidProvider(targetUid);
      await prefs.remove(
        '${AppConstants.prefLocalTransactionsPrefix}$targetUid',
      );
    }
    await prefs.remove(AppConstants.prefDailyRateKey);
    await prefs.remove(AppConstants.prefDisplayCurrencyKey);
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Non-fatal if Google session wasn't active.
      }
    }
    final auth = _auth;
    if (auth != null) {
      await auth.signOut();
      await prefs.remove(AppConstants.prefLocalCurrentUserKey);
      return;
    }
    await prefs.remove(AppConstants.prefLocalCurrentUserKey);
    _localAuthController.add(null);
  }

  AppUser? _mapCloudUser(User? user) {
    if (user == null || user.isAnonymous) return null;
    final hasGoogle = user.providerData
        .any((info) => info.providerId == GoogleAuthProvider.PROVIDER_ID);
    final stored = _readUidProvider(user.uid);
    final method = hasGoogle
        ? AuthSignInMethod.google
        : (stored ?? AuthSignInMethod.emailPassword);

    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      isCloudAccount: true,
      signInMethod: method,
    );
  }

  Map<String, Map<String, dynamic>> _readAuthPolicyRegistry() {
    final raw = prefs.getString(AppConstants.prefAuthPolicyRegistryKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAuthPolicyLocally({
    required String emailHash,
    required String provider,
    required String status,
    required String uid,
  }) async {
    final registry = _readAuthPolicyRegistry();
    final existing = registry[emailHash];
    final nextStatus =
        (existing?['status'] == 'deleted') ? 'deleted' : status;
    final nextProvider =
        (existing?['provider'] as String?) ?? provider;
    registry[emailHash] = {
      'provider': nextProvider,
      'status': nextStatus,
      'ownerUid': uid,
    };
    await prefs.setString(
      AppConstants.prefAuthPolicyRegistryKey,
      jsonEncode(registry),
    );
  }

  Map<String, String> _readUidProviderMap() {
    final raw = prefs.getString(AppConstants.prefUidProviderMapKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  AuthSignInMethod? _readUidProvider(String uid) {
    final raw = _readUidProviderMap()[uid];
    if (raw == null || raw.isEmpty) return null;
    return AuthSignInMethod.fromValue(raw);
  }

  Future<void> _saveUidProvider(String uid, AuthSignInMethod method) async {
    final map = _readUidProviderMap();
    map[uid] = method.value;
    await prefs.setString(
      AppConstants.prefUidProviderMapKey,
      jsonEncode(map),
    );
  }

  Future<void> _removeUidProvider(String uid) async {
    final map = _readUidProviderMap();
    if (map.remove(uid) != null) {
      await prefs.setString(
        AppConstants.prefUidProviderMapKey,
        jsonEncode(map),
      );
    }
  }

  Map<String, Map<String, dynamic>> _readLocalAccounts() {
    final raw = prefs.getString(AppConstants.prefLocalAuthAccountsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)),
      );
    } catch (_) {
      return {};
    }
  }

  AppUser? _readLocalCurrentUser() {
    final raw = prefs.getString(AppConstants.prefLocalCurrentUserKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final uid = (map['uid'] as String?) ?? '';
      if (uid.isEmpty) return null;
      return AppUser(
        uid: uid,
        email: (map['email'] as String?) ?? '',
        displayName: (map['displayName'] as String?) ?? '',
        isCloudAccount: false,
        signInMethod: AuthSignInMethod.fromValue(map['provider'] as String?),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _persistLocalCurrentUser(AppUser user) async {
    await prefs.setString(
      AppConstants.prefLocalCurrentUserKey,
      jsonEncode({
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        'provider': user.signInMethod.value,
      }),
    );
  }

  static String _localPasswordDigest(String email, String password, String salt) {
    final input = utf8.encode('$salt::$email::$password');
    var h1 = 0x811c9dc5;
    var h2 = 0x01000193;
    for (final byte in input) {
      h1 ^= byte;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 ^= (byte + 31);
      h2 = (h2 * 0x85ebca6b) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}';
  }
}
