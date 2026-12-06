import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Live dual-currency pair computed at the active SYP/USD exchange rate.
final class CurrencyValues {
  const CurrencyValues({
    required this.amountUSD,
    required this.amountSYP,
  });

  final double amountUSD;
  final double amountSYP;
}

/// Pure dual-currency calculator.
abstract final class CurrencyCalculator {
  /// Rounds a double to 2 decimal places for USD precision.
  static double round2(double value) => double.parse(value.toStringAsFixed(2));

  /// Rounds a double to 1 decimal place (e.g., spent percentage).
  static double round1(double value) => double.parse(value.toStringAsFixed(1));

  /// Converts a USD amount to SYP at [currentRate].
  static int usdToSyp(double usdAmount, double currentRate) {
    final rate =
        currentRate > 0 ? currentRate : AppConstants.defaultExchangeRate;
    return (usdAmount * rate).round();
  }

  /// Converts a SYP amount to USD at [currentRate].
  static double sypToUsd(num sypAmount, double currentRate) {
    final rate =
        currentRate > 0 ? currentRate : AppConstants.defaultExchangeRate;
    return round2(sypAmount / rate);
  }

  /// Computes the exact SYP received when exchanging [usdAmount] at [exchangeRate].
  static int calculateConvertedSyp({
    required double usdAmount,
    required double exchangeRate,
  }) {
    return (usdAmount * exchangeRate).round();
  }

  /// Computes live USD and SYP values for a native [amount] in [currency] at [exchangeRate].
  static CurrencyValues calculate({
    required double amount,
    required CurrencyCode currency,
    double exchangeRate = AppConstants.defaultExchangeRate,
  }) {
    final rate =
        exchangeRate > 0 ? exchangeRate : AppConstants.defaultExchangeRate;

    if (currency == CurrencyCode.syp) {
      return CurrencyValues(
        amountSYP: amount.roundToDouble(),
        amountUSD: round2(amount / rate),
      );
    }

    return CurrencyValues(
      amountUSD: round2(amount),
      amountSYP: (amount * rate).roundToDouble(),
    );
  }
}
