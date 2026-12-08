import 'package:expense_tracker/core/l10n/app_localizations.dart';

/// Normalized, provider-agnostic authentication error codes.
enum AuthErrorCode {
  invalidEmail,
  wrongCredentials,
  emailAlreadyInUse,
  weakPassword,
  userDisabled,
  tooManyRequests,
  networkError,
  serviceUnavailable,
  googleCanceled,
  googleNotConfigured,
  useGoogleSignInInstead,
  useEmailSignInInstead,
  accountDeleted,
  recentLoginRequired,
  unknown,
}

/// Maps backend authentication codes to clean, localized user-facing messages
/// that never leak internal SDK names, raw stack traces, or technical codes.
abstract final class AuthErrorMapper {
  static AuthErrorCode fromCode(String? code, {String? rawMessage}) {
    final normalized = (code ?? '').trim().toLowerCase();
    final msgUpper = (rawMessage ?? '').toUpperCase();

    if (msgUpper.contains('CONFIGURATION_NOT_FOUND') ||
        msgUpper.contains('OPERATION_NOT_ALLOWED')) {
      return AuthErrorCode.serviceUnavailable;
    }

    return switch (normalized) {
      'invalid-email' => AuthErrorCode.invalidEmail,
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' ||
      'invalid-login-credentials' =>
        AuthErrorCode.wrongCredentials,
      'email-already-in-use' ||
      'account-exists-with-different-credential' =>
        AuthErrorCode.emailAlreadyInUse,
      'weak-password' => AuthErrorCode.weakPassword,
      'user-disabled' => AuthErrorCode.userDisabled,
      'too-many-requests' => AuthErrorCode.tooManyRequests,
      'network-request-failed' ||
      'unavailable' ||
      'timeout' =>
        AuthErrorCode.networkError,
      'operation-not-allowed' ||
      'configuration-not-found' ||
      'admin-restricted-operation' =>
        AuthErrorCode.serviceUnavailable,
      'requires-recent-login' => AuthErrorCode.recentLoginRequired,
      'google-canceled' => AuthErrorCode.googleCanceled,
      'google-not-configured' => AuthErrorCode.googleNotConfigured,
      'use-google-instead' => AuthErrorCode.useGoogleSignInInstead,
      'use-email-instead' => AuthErrorCode.useEmailSignInInstead,
      'account-deleted' => AuthErrorCode.accountDeleted,
      _ => AuthErrorCode.unknown,
    };
  }

  static String localize(AuthErrorCode code, AppLocalizations l10n) {
    return switch (code) {
      AuthErrorCode.invalidEmail => l10n.authErrInvalidEmail,
      AuthErrorCode.wrongCredentials => l10n.authErrWrongCredentials,
      AuthErrorCode.emailAlreadyInUse => l10n.authErrEmailInUse,
      AuthErrorCode.weakPassword => l10n.authErrWeakPassword,
      AuthErrorCode.userDisabled => l10n.authErrUserDisabled,
      AuthErrorCode.tooManyRequests => l10n.authErrTooManyRequests,
      AuthErrorCode.networkError => l10n.authErrNetwork,
      AuthErrorCode.serviceUnavailable => l10n.authErrServiceUnavailable,
      AuthErrorCode.googleCanceled => l10n.authErrGoogleCanceled,
      AuthErrorCode.googleNotConfigured => l10n.authErrGoogleNotConfigured,
      AuthErrorCode.useGoogleSignInInstead => l10n.authErrUseGoogleInstead,
      AuthErrorCode.useEmailSignInInstead => l10n.authErrUseEmailInstead,
      AuthErrorCode.accountDeleted => l10n.authErrAccountDeleted,
      AuthErrorCode.recentLoginRequired => l10n.authErrRecentLoginRequired,
      AuthErrorCode.unknown => l10n.authErrGeneric,
    };
  }
}

/// Clean authentication exception carrying a typed [AuthErrorCode].
class AppAuthException implements Exception {
  const AppAuthException(this.code);

  final AuthErrorCode code;

  @override
  String toString() => 'AppAuthException(${code.name})';
}
