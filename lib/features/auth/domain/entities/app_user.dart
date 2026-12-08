import 'package:equatable/equatable.dart';

/// Authentication provider used to create / access an account.
enum AuthSignInMethod {
  emailPassword('email'),
  google('google');

  const AuthSignInMethod(this.value);
  final String value;

  static AuthSignInMethod fromValue(String? raw) {
    return raw == 'google'
        ? AuthSignInMethod.google
        : AuthSignInMethod.emailPassword;
  }
}

/// Pure domain user profile representing an authenticated account.
class AppUser extends Equatable {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName = '',
    this.isCloudAccount = true,
    this.signInMethod = AuthSignInMethod.emailPassword,
  });

  final String uid;
  final String email;
  final String displayName;
  final bool isCloudAccount;
  final AuthSignInMethod signInMethod;

  bool get isGoogleSignIn => signInMethod == AuthSignInMethod.google;
  bool get isEmailSignIn => signInMethod == AuthSignInMethod.emailPassword;

  /// Friendly display name falling back to the email prefix.
  String get effectiveName {
    final trimmed = displayName.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final atIndex = email.indexOf('@');
    if (atIndex > 0) return email.substring(0, atIndex);
    return email;
  }

  /// First word of the user's name for warm greetings.
  String get firstName {
    final parts = effectiveName.split(RegExp(r'\s+'));
    return parts.firstWhere((p) => p.isNotEmpty, orElse: () => effectiveName);
  }

  /// 1-2 uppercase initials for the compact header avatar pill.
  String get initials {
    final parts = effectiveName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }

  @override
  List<Object?> get props => [
        uid,
        email,
        displayName,
        isCloudAccount,
        signInMethod,
      ];
}
