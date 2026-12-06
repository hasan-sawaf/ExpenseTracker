import 'dart:async';
import 'dart:convert';

import 'package:expense_tracker/core/config/env_config.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/features/auth/domain/entities/app_user.dart';
import 'package:expense_tracker/features/auth/presentation/utils/auth_error_mapper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Manages real Email/Password & Google authentication, persistent user sessions,
/// and encrypted session storage.
class FirebaseAuthService {
  FirebaseAuthService({
    required this.secureStorage,
    required this.prefs,
    this.uuid = const Uuid(),
  });

  final SecureStorageService secureStorage;
  final SharedPreferences prefs;
  final Uuid uuid;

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
        token = await cloudUser.getIdToken();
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

  Future<AppUser> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final auth = _auth;

    if (auth != null) {
      try {
        final cred = await auth.signInWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        );
        final mapped = _mapCloudUser(cred.user);
        if (mapped == null) {
          throw const AppAuthException(AuthErrorCode.unknown);
        }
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

    // Local persistent multi-account fallback (desktop / offline preview)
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

    final user = AppUser(
      uid: record['uid'] as String,
      email: normalizedEmail,
      displayName: (record['displayName'] as String?) ?? '',
      isCloudAccount: false,
    );
    await _persistLocalCurrentUser(user);
    await syncSecureSession(user);
    _localAuthController.add(user);
    return user;
  }

  Future<AppUser> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) {
      throw const AppAuthException(AuthErrorCode.googleNotConfigured);
    }

    try {
      await _ensureGoogleInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AppAuthException(AuthErrorCode.googleNotConfigured);
      }

      final googleAccount = await GoogleSignIn.instance.authenticate();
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

      final mapped = AppUser(
        uid: rawUser.uid,
        email: rawUser.email ?? googleAccount.email,
        displayName: (rawUser.displayName?.trim().isNotEmpty ?? false)
            ? rawUser.displayName!.trim()
            : (googleAccount.displayName ?? ''),
        isCloudAccount: true,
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

  Future<AppUser> registerWithEmailPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final trimmedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final auth = _auth;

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
        final mapped = AppUser(
          uid: refreshed.uid,
          email: refreshed.email ?? normalizedEmail,
          displayName: trimmedName.isNotEmpty
              ? trimmedName
              : (refreshed.displayName ?? ''),
          isCloudAccount: true,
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
    if (accounts.containsKey(normalizedEmail)) {
      throw const AppAuthException(AuthErrorCode.emailAlreadyInUse);
    }

    final uid = 'local_${uuid.v4()}';
    final salt = uuid.v4();
    accounts[normalizedEmail] = {
      'uid': uid,
      'email': normalizedEmail,
      'displayName': trimmedName,
      'salt': salt,
      'passwordHash': _localPasswordDigest(normalizedEmail, password, salt),
    };
    await prefs.setString(
      AppConstants.prefLocalAuthAccountsKey,
      jsonEncode(accounts),
    );

    final user = AppUser(
      uid: uid,
      email: normalizedEmail,
      displayName: trimmedName,
      isCloudAccount: false,
    );
    await _persistLocalCurrentUser(user);
    await syncSecureSession(user);
    _localAuthController.add(user);
    return user;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    final auth = _auth;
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

  /// Signs out cleanly from both cloud auth and Google Sign-In and clears secure tokens.
  Future<void> signOut() async {
    await secureStorage.clearAuthSession();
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
      return;
    }
    await prefs.remove(AppConstants.prefLocalCurrentUserKey);
    _localAuthController.add(null);
  }

  static AppUser? _mapCloudUser(User? user) {
    if (user == null || user.isAnonymous) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      isCloudAccount: true,
    );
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
