import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted key-value storage backed by Android KeyStore (AES-GCM / RSA-OAEP)
/// and iOS Keychain for sensitive tokens, session identifiers, and private keys.
///
/// Never store sensitive credentials, auth tokens, or private keys in
/// `SharedPreferences` or plaintext files — use [SecureStorageService] instead.
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(resetOnError: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _storage;

  static const String keyAuthUid = 'secure_auth_uid';
  static const String keyAuthIdToken = 'secure_auth_id_token';
  static const String keyAuthEmail = 'secure_auth_email';
  static const String keyPrivateApiSecret = 'secure_private_api_secret';
  static const String _hiveKeyPrefix = 'secure_hive_aes256_';

  /// Returns the deterministic 32-byte AES-256 encryption key scoped exclusively
  /// to [uidHash], generating and storing one securely on first access.
  Future<Uint8List> getOrCreateHiveKey(String uidHash) async {
    final storageKey = '$_hiveKeyPrefix$uidHash';
    final existing = await _storage.read(key: storageKey);
    if (existing != null && existing.isNotEmpty) {
      try {
        final decoded = base64Url.decode(existing);
        if (decoded.length == 32) {
          return Uint8List.fromList(decoded);
        }
      } catch (_) {
        // Fall through and regenerate key if stored value is malformed.
      }
    }

    final rng = Random.secure();
    final bytes = Uint8List.fromList(
      List<int>.generate(32, (_) => rng.nextInt(256)),
    );
    await _storage.write(key: storageKey, value: base64UrlEncode(bytes));
    return bytes;
  }

  /// Permanently removes the AES-256 Hive key for [uidHash] when wiping cache.
  Future<void> deleteHiveKey(String uidHash) =>
      _storage.delete(key: '$_hiveKeyPrefix$uidHash');

  Future<void> writeSecret(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  Future<String?> readSecret(String key) => _storage.read(key: key);

  Future<void> deleteSecret(String key) => _storage.delete(key: key);

  Future<void> saveAuthSession({
    required String uid,
    String? idToken,
    String? email,
  }) async {
    await _storage.write(key: keyAuthUid, value: uid);
    if (idToken != null && idToken.isNotEmpty) {
      await _storage.write(key: keyAuthIdToken, value: idToken);
    }
    if (email != null && email.isNotEmpty) {
      await _storage.write(key: keyAuthEmail, value: email);
    } else {
      await _storage.delete(key: keyAuthEmail);
    }
  }

  Future<String?> readAuthIdToken() => _storage.read(key: keyAuthIdToken);

  Future<String?> readAuthUid() => _storage.read(key: keyAuthUid);

  Future<void> clearAuthSession() async {
    await Future.wait([
      _storage.delete(key: keyAuthUid),
      _storage.delete(key: keyAuthIdToken),
      _storage.delete(key: keyAuthEmail),
    ]);
  }

  Future<void> clearAll() => _storage.deleteAll();
}
