import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Wraps Firebase Authentication and persists sensitive session tokens
/// inside encrypted [SecureStorageService] (KeyStore / Keychain).
class FirebaseAuthService {
  const FirebaseAuthService({required this.secureStorage});

  final SecureStorageService secureStorage;

  bool get isFirebaseInitialized => Firebase.apps.isNotEmpty;

  FirebaseAuth? get _auth =>
      isFirebaseInitialized ? FirebaseAuth.instance : null;

  User? get currentUser => _auth?.currentUser;

  Stream<User?> authStateChanges() =>
      _auth?.authStateChanges() ?? Stream<User?>.value(null);

  Stream<User?> idTokenChanges() =>
      _auth?.idTokenChanges() ?? Stream<User?>.value(null);

  Future<void> syncSecureSession(User? user) async {
    if (user == null) {
      await secureStorage.clearAuthSession();
      return;
    }
    try {
      final token = await user.getIdToken();
      await secureStorage.saveAuthSession(
        uid: user.uid,
        idToken: token,
        email: user.email,
      );
    } catch (_) {
      // Non-fatal if token refresh fails offline.
    }
  }

  /// Ensures an authenticated session exists (signs in anonymously if none).
  Future<User?> ensureSignedIn() async {
    final auth = _auth;
    if (auth == null) return null;
    final user =
        auth.currentUser ?? (await auth.signInAnonymously()).user;
    await syncSecureSession(user);
    return user;
  }

  Future<User?> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) return null;
    final cred = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await syncSecureSession(cred.user);
    return cred.user;
  }

  /// Creates an email/password account or upgrades the current anonymous session.
  Future<User?> registerOrLinkWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) return null;

    final user = auth.currentUser;
    if (user != null && user.isAnonymous) {
      final credential = EmailAuthProvider.credential(
        email: email.trim(),
        password: password,
      );
      final linked = await user.linkWithCredential(credential);
      await syncSecureSession(linked.user);
      return linked.user;
    }

    final cred = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await syncSecureSession(cred.user);
    return cred.user;
  }

  Future<void> signOut() async {
    final auth = _auth;
    if (auth == null) return;
    await secureStorage.clearAuthSession();
    await auth.signOut();
    final anon = (await auth.signInAnonymously()).user;
    await syncSecureSession(anon);
  }
}
