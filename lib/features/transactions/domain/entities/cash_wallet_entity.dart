import 'package:equatable/equatable.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';

/// Tracks actual cash balances in hand per currency (`USD` and `SYP`) after
/// any recorded USD -> SYP exchanges, and computes live combined totals using
/// the active SYP/USD exchange rate.
class CashWalletEntity extends Equatable {
  const CashWalletEntity({
    required this.usdIncomeTotal,
    required this.sypIncomeTotal,
    required this.convertedUSD,
    required this.convertedSYP,
    required this.remainingUnconvertedUSD,
    required this.usdExpensesTotal,
    required this.sypExpensesTotal,
    required this.walletUSD,
    required this.walletSYP,
  });

  static const CashWalletEntity empty = CashWalletEntity(
    usdIncomeTotal: 0,
    sypIncomeTotal: 0,
    convertedUSD: 0,
    convertedSYP: 0,
    remainingUnconvertedUSD: 0,
    usdExpensesTotal: 0,
    sypExpensesTotal: 0,
    walletUSD: 0,
    walletSYP: 0,
  );

  final double usdIncomeTotal;
  final int sypIncomeTotal;
  final double convertedUSD;
  final int convertedSYP;
  final double remainingUnconvertedUSD;
  final double usdExpensesTotal;
  final int sypExpensesTotal;

  /// Current USD cash in hand: `usdIncomeTotal - convertedUSD - usdExpensesTotal`.
  final double walletUSD;

  /// Current SYP cash in hand: `sypIncomeTotal + convertedSYP - sypExpensesTotal`.
  final int walletSYP;

  /// Combined net balance expressed in USD using [currentRate] (SYP per 1 USD):
  /// `currentUSD + (currentSYP / currentRate)`.
  double combinedBalanceInUsd(double currentRate) {
    final rate =
        currentRate > 0 ? currentRate : AppConstants.defaultExchangeRate;
    return CurrencyCalculator.round2(walletUSD + (walletSYP / rate));
  }

  /// Combined net balance expressed in SYP using [currentRate] (SYP per 1 USD):
  /// `currentSYP + (currentUSD * currentRate)`.
  int combinedBalanceInSyp(double currentRate) {
    final rate =
        currentRate > 0 ? currentRate : AppConstants.defaultExchangeRate;
    return (walletSYP + (walletUSD * rate)).round();
  }

  @override
  List<Object?> get props => [
        usdIncomeTotal,
        sypIncomeTotal,
        convertedUSD,
        convertedSYP,
        remainingUnconvertedUSD,
        usdExpensesTotal,
        sypExpensesTotal,
        walletUSD,
        walletSYP,
      ];
}
