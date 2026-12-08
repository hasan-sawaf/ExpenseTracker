import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Produces a domain-separated, lowercase SHA-256 hex digest of [email].
///
/// Used as a privacy-preserving key for account provider & deleted-account
/// policy lookups without exposing plaintext email addresses in public indices.
String hashNormalizedEmail(String email) {
  final normalized = email.trim().toLowerCase();
  final bytes = utf8.encode('expensetracker:auth_policy:v1:$normalized');
  return sha256.convert(bytes).toString();
}
