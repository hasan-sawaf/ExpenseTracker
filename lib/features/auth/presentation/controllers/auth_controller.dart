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
  bool _isDeletingAccount = false;
  int _authEventEpoch = 0;

  bool get isCloudReady => authService.isCloudAuthReady;
  bool get isAuthenticated => user.value != null;
  bool get isGoogleUser => user.value?.isGoogleSignIn ?? false;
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
    if (user.value != null) {
      unawaited(authService.ensurePolicyRecordedForUser(user.value!));
    }

    _authSub = authService.authStateChanges().listen((nextUser) {
      unawaited(_handleAuthStreamEvent(nextUser));
    });
  }

  Future<void> _handleAuthStreamEvent(AppUser? nextUser) async {
    if (_isDeletingAccount) return;
    final eventEpoch = ++_authEventEpoch;

    // Ignore stale stream emissions that no longer match the authoritative
    // currentUser (e.g. delayed login emission arriving after signOut()).
    if (nextUser != null && authService.currentUser?.uid != nextUser.uid) {
      return;
    }

    final prevUser = user.value;
    if (nextUser == null) {
      if (prevUser != null || sessionCoordinator.activeUid != null) {
        await sessionCoordinator.teardownSession();
        if (eventEpoch != _authEventEpoch || _isDeletingAccount) return;
      }
      if (authService.currentUser != null) return;
      user.value = null;
      await authService.syncSecureSession(null);
      if (prevUser != null) {
        _notifyRouter();
      }
      return;
    }

    if (sessionCoordinator.activeUid != nextUser.uid) {
      await sessionCoordinator.activateSession(nextUser);
      if (eventEpoch != _authEventEpoch || _isDeletingAccount) return;
    }

    if (authService.currentUser?.uid != nextUser.uid) return;
    final changed = prevUser != nextUser;
    user.value = nextUser;
    unawaited(authService.syncSecureSession(nextUser));
    unawaited(authService.ensurePolicyRecordedForUser(nextUser));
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
    _authEventEpoch++;
    isBusy.value = true;
    errorCode.value = null;
    try {
      final signedInUser = await authService.signInWithEmailPassword(
        email: email,
        password: password,
      );
      _authEventEpoch++;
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
    _authEventEpoch++;
    isBusy.value = true;
    errorCode.value = null;
    try {
      final signedInUser = await authService.signInWithGoogle();
      _authEventEpoch++;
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
    _authEventEpoch++;
    isBusy.value = true;
    errorCode.value = null;
    try {
      final createdUser = await authService.registerWithEmailPassword(
        fullName: fullName,
        email: email,
        password: password,
      );
      _authEventEpoch++;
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
    _authEventEpoch++;
    isBusy.value = true;
    errorCode.value = null;
    try {
      final activeUid = user.value?.uid ?? sessionCoordinator.activeUid;
      // Stop sync, reset all controllers & text fields, and permanently wipe
      // all locally cached Hive boxes, encryption keys, and user prefs so no
      // local data for this user remains on disk after sign-out.
      if (activeUid != null && activeUid.trim().isNotEmpty) {
        await sessionCoordinator.deleteUserDataAndTeardown(activeUid);
      } else {
        await sessionCoordinator.teardownSession();
      }
      await authService.signOut(uid: activeUid);
      _authEventEpoch++;
      user.value = null;
      _notifyRouter();
    } catch (_) {
      errorCode.value = AuthErrorCode.unknown;
    } finally {
      isBusy.value = false;
    }
  }

  bool needsRecentLoginForDelete() => authService.needsRecentReauthForDelete();

  Future<bool> reauthenticatePasswordForDelete(String password) async {
    errorCode.value = null;
    try {
      await authService.reauthenticateWithPassword(
        email: email,
        password: password,
      );
      return true;
    } on AppAuthException catch (e) {
      errorCode.value = e.code;
      return false;
    } catch (_) {
      errorCode.value = AuthErrorCode.unknown;
      return false;
    }
  }

  Future<bool> reauthenticateGoogleForDelete() async {
    errorCode.value = null;
    try {
      await authService.reauthenticateWithGoogle();
      return true;
    } on AppAuthException catch (e) {
      if (e.code != AuthErrorCode.googleCanceled) {
        errorCode.value = e.code;
      }
      return false;
    } catch (_) {
      errorCode.value = AuthErrorCode.unknown;
      return false;
    }
  }

  /// Permanently wipes all cloud & local user data, deletes the auth account,
  /// locks future sign-in for that email/Google identity, and returns to Login.
  Future<bool> deleteAccount({required bool isOnline}) async {
    final targetUser = user.value;
    if (targetUser == null) return false;
    if (targetUser.isCloudAccount && !isOnline) {
      errorCode.value = AuthErrorCode.networkError;
      return false;
    }

    _authEventEpoch++;
    _isDeletingAccount = true;
    isBusy.value = true;
    errorCode.value = null;
    try {
      await authService.deleteCurrentAccount(
        targetUser: targetUser,
        onWipeLocalData: (uid) =>
            sessionCoordinator.deleteUserDataAndTeardown(uid),
      );
      _authEventEpoch++;
      user.value = null;
      _notifyRouter();
      return true;
    } on AppAuthException catch (e) {
      errorCode.value = e.code;
      return false;
    } catch (_) {
      errorCode.value = AuthErrorCode.unknown;
      return false;
    } finally {
      _isDeletingAccount = false;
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
