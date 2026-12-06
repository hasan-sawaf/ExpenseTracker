import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Dual-currency snapshot values computed at transaction creation or update time.
final class CurrencyValues {
  const CurrencyValues({
    required this.amountUSD,
    required this.amountSYP,
  });

  final double amountUSD;
  final double amountSYP;
}

/// Pure dual-currency calculator (1:1 port of backend/src/utils/currency.js).
abstract final class CurrencyCalculator {
  /// Rounds a double to 2 decimal places for USD precision.
  static double round2(double value) => double.parse(value.toStringAsFixed(2));

  /// Rounds a double to 1 decimal place (e.g., spent percentage).
  static double round1(double value) => double.parse(value.toStringAsFixed(1));

  /// Computes equivalent USD and SYP values for a transaction using its daily exchange rate.
  static CurrencyValues calculate({
    required double amount,
    required CurrencyCode currency,
    double exchangeRate = AppConstants.defaultExchangeRate,
  }) {
    assert(exchangeRate > 0, 'Exchange rate must be greater than 0');

    if (currency == CurrencyCode.syp) {
      return CurrencyValues(
        amountSYP: round2(amount),
        amountUSD: round2(amount / exchangeRate),
      );
    }

    return CurrencyValues(
      amountUSD: round2(amount),
      amountSYP: (amount * exchangeRate).roundToDouble(),
    );
  }

  /// Computes the SYP received when converting [usdAmount] at [exchangeRate].
  static int calculateConvertedSyp({
    required double usdAmount,
    required double exchangeRate,
  }) {
    return (usdAmount * exchangeRate).round();
  }
}
