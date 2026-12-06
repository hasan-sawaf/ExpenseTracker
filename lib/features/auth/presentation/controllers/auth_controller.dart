import 'dart:async';

import 'package:expense_tracker/features/auth/data/firebase_auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

/// GetX ViewModel managing Firebase Authentication state and encrypted session sync.
class AuthController extends GetxController {
  AuthController({required this.authService});

  final FirebaseAuthService authService;

  final Rxn<User> user = Rxn<User>();
  final RxBool isBusy = false.obs;
  final RxnString errorMessage = RxnString();

  StreamSubscription<User?>? _tokenSub;

  bool get isFirebaseReady => authService.isFirebaseInitialized;
  bool get isSignedIn => user.value != null;
  bool get isAnonymous => user.value?.isAnonymous ?? true;
  String? get email => user.value?.email;
  String? get uid => user.value?.uid;

  @override
  void onInit() {
    super.onInit();
    user.value = authService.currentUser;
    _tokenSub = authService.idTokenChanges().listen((u) {
      user.value = u;
      authService.syncSecureSession(u);
    });
  }

  Future<bool> signIn(String email, String password) async {
    isBusy.value = true;
    errorMessage.value = null;
    try {
      await authService.signInWithEmailPassword(
        email: email,
        password: password,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      errorMessage.value = e.message ?? e.code;
      return false;
    } catch (e) {
      errorMessage.value = e.toString();
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<bool> registerOrUpgrade(String email, String password) async {
    isBusy.value = true;
    errorMessage.value = null;
    try {
      await authService.registerOrLinkWithEmailPassword(
        email: email,
        password: password,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      errorMessage.value = e.message ?? e.code;
      return false;
    } catch (e) {
      errorMessage.value = e.toString();
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> signOut() async {
    isBusy.value = true;
    errorMessage.value = null;
    try {
      await authService.signOut();
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isBusy.value = false;
    }
  }

  @override
  void onClose() {
    _tokenSub?.cancel();
    super.onClose();
  }
}
