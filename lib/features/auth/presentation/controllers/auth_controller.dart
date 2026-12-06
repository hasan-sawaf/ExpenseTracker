import 'dart:async';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/session/account_session_coordinator.dart';
import 'package:expense_tracker/features/auth/data/firebase_auth_service.dart';
import 'package:expense_tracker/features/auth/domain/entities/app_user.dart';
import 'package:expense_tracker/features/auth/presentation/utils/auth_error_mapper.dart';
import 'package:expense_tracker/features/transactions/data/datasources/firestore_transaction_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// GetX ViewModel managing real user authentication, persistent sessions,
/// strict per-account storage/controller lifecycle coordination, onboarding
/// completion state, and GoRouter auth redirect notifications.
class AuthController extends GetxController {
  AuthController({
    required this.authService,
    required this.prefs,
    required this.sessionCoordinator,
    this.firestoreDataSource,
  });

  final FirebaseAuthService authService;
  final SharedPreferences prefs;
  final AccountSessionCoordinator sessionCoordinator;
  final FirestoreTransactionDataSource? firestoreDataSource;

  final Rxn<AppUser> user = Rxn<AppUser>();
  final RxBool hasSeenOnboarding = false.obs;
  final RxBool isBusy = false.obs;
  final Rxn<AuthErrorCode> errorCode = Rxn<AuthErrorCode>();

  /// Notifies [GoRouter] whenever auth state or onboarding completion changes.
  final ChangeNotifier routerRefreshNotifier = _RouterRefreshNotifier();

  StreamSubscription<AppUser?>? _authSub;

  bool get isCloudReady => authService.isCloudAuthReady;
  bool get isAuthenticated => user.value != null;
  String? get uid => user.value?.uid;
  String get email => user.value?.email ?? '';
  String get displayName => user.value?.effectiveName ?? '';
  String get firstName => user.value?.firstName ?? '';
  String get initials => user.value?.initials ?? '?';

  @override
  void onInit() {
    super.onInit();
    hasSeenOnboarding.value =
        prefs.getBool(AppConstants.prefHasSeenOnboardingKey) ?? false;
    user.value = authService.currentUser;

    // If a returning user already has a persisted session, mark onboarding seen.
    if (user.value != null && !hasSeenOnboarding.value) {
      hasSeenOnboarding.value = true;
      prefs.setBool(AppConstants.prefHasSeenOnboardingKey, true);
    }

    _authSub = authService.authStateChanges().listen((nextUser) {
      unawaited(_handleAuthStreamEvent(nextUser));
    });
  }

  Future<void> _handleAuthStreamEvent(AppUser? nextUser) async {
    final prevUser = user.value;
    if (nextUser == null) {
      if (prevUser != null || sessionCoordinator.activeUid != null) {
        await sessionCoordinator.teardownSession();
      }
      user.value = null;
      await authService.syncSecureSession(null);
      if (prevUser != null) {
        _notifyRouter();
      }
      return;
    }

    if (sessionCoordinator.activeUid != nextUser.uid) {
      await sessionCoordinator.activateSession(nextUser);
    }

    final changed = prevUser != nextUser;
    user.value = nextUser;
    unawaited(authService.syncSecureSession(nextUser));
    if (changed) {
      _notifyRouter();
    }
  }

  void clearError() => errorCode.value = null;

  Future<void> completeOnboarding() async {
    if (hasSeenOnboarding.value) return;
    hasSeenOnboarding.value = true;
    await prefs.setBool(AppConstants.prefHasSeenOnboardingKey, true);
    _notifyRouter();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    isBusy.value = true;
    errorCode.value = null;
    try {
      final signedInUser = await authService.signInWithEmailPassword(
        email: email,
        password: password,
      );
      await sessionCoordinator.activateSession(signedInUser);
      user.value = signedInUser;
      unawaited(
        firestoreDataSource?.upsertUserProfile(
          displayName: signedInUser.displayName,
          email: signedInUser.email,
        ),
      );
      _notifyRouter();
      return true;
    } on AppAuthException catch (e) {
      errorCode.value = e.code;
      return false;
    } catch (_) {
      errorCode.value = AuthErrorCode.unknown;
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<bool> signInWithGoogle({
    double defaultDailyRate = AppConstants.defaultExchangeRate,
  }) async {
    isBusy.value = true;
    errorCode.value = null;
    try {
      final signedInUser = await authService.signInWithGoogle();
      await sessionCoordinator.activateSession(signedInUser);
      user.value = signedInUser;
      // Preserve any existing cloud `defaultDailyRate` for returning Google users
      // instead of overwriting it with the fallback default.
      unawaited(
        firestoreDataSource?.upsertUserProfile(
          displayName: signedInUser.displayName,
          email: signedInUser.email,
        ),
      );
      _notifyRouter();
      return true;
    } on AppAuthException catch (e) {
      if (e.code != AuthErrorCode.googleCanceled) {
        errorCode.value = e.code;
      }
      return false;
    } catch (_) {
      errorCode.value = AuthErrorCode.unknown;
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    double defaultDailyRate = AppConstants.defaultExchangeRate,
  }) async {
    isBusy.value = true;
    errorCode.value = null;
    try {
      final createdUser = await authService.registerWithEmailPassword(
        fullName: fullName,
        email: email,
        password: password,
      );
      await sessionCoordinator.activateSession(createdUser);
      user.value = createdUser;
      unawaited(
        firestoreDataSource?.upsertUserProfile(
          displayName: createdUser.displayName,
          email: createdUser.email,
          defaultDailyRate: defaultDailyRate,
          isInitialCreate: true,
        ),
      );
      _notifyRouter();
      return true;
    } on AppAuthException catch (e) {
      errorCode.value = e.code;
      return false;
    } catch (_) {
      errorCode.value = AuthErrorCode.unknown;
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    isBusy.value = true;
    errorCode.value = null;
    try {
      await authService.sendPasswordResetEmail(email);
      return true;
    } on AppAuthException catch (e) {
      errorCode.value = e.code;
      return false;
    } catch (_) {
      errorCode.value = AuthErrorCode.unknown;
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> signOut() async {
    isBusy.value = true;
    errorCode.value = null;
    try {
      // Tear down sync listeners, all controller state, and active Hive boxes
      // BEFORE signing out so zero data can ever leak into the next session.
      await sessionCoordinator.teardownSession();
      await authService.signOut();
      user.value = null;
      _notifyRouter();
    } catch (_) {
      errorCode.value = AuthErrorCode.unknown;
    } finally {
      isBusy.value = false;
    }
  }

  void _notifyRouter() {
    (routerRefreshNotifier as _RouterRefreshNotifier).trigger();
  }

  @override
  void onClose() {
    _authSub?.cancel();
    routerRefreshNotifier.dispose();
    super.onClose();
  }
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}
