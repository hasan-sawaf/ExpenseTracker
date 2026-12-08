/// Base class for data-layer exceptions before translation into [Failure].
sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Machine-readable validation categories for localized presentation feedback.
enum TransactionValidationCode {
  generic,
  titleRequired,
  amountMustBePositive,
  notesTooLong,
  noIncomeAvailable,
  expenseExceedsBalance,
  incomeEditBelowExpenses,
  incomeDeleteWithExpenses,
  conversionExceedsIncome,
}

final class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    this.fieldErrors = const {},
    this.code = TransactionValidationCode.generic,
    this.availableUsd,
    this.availableSyp,
  });

  final Map<String, String> fieldErrors;
  final TransactionValidationCode code;
  final double? availableUsd;
  final int? availableSyp;
}

final class NotFoundException extends AppException {
  const NotFoundException(super.message);
}

final class FirestoreDataException extends AppException {
  const FirestoreDataException(super.message, {this.code});
  final String? code;
}

final class AuthException extends AppException {
  const AuthException(super.message, {this.code});
  final String? code;
}

final class SessionMismatchException extends AppException {
  const SessionMismatchException([
    super.message = 'Active account session changed. Operation aborted safely.',
  ]);
}

final class ExchangeRateApiException extends AppException {
  const ExchangeRateApiException(
    super.message, {
    required this.code,
    this.retryAfterSeconds,
  });

  /// Machine-readable error code (`rate_limited`, `network`, `server`, `parse`).
  final String code;
  final int? retryAfterSeconds;
}
