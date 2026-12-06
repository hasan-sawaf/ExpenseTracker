import 'package:equatable/equatable.dart';

/// Tracks real physical cash remaining in hand per currency after USD -> SYP exchanges.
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

  /// Actual USD cash remaining: usdIncomeTotal - convertedUSD - usdExpensesTotal.
  final double walletUSD;

  /// Actual SYP cash remaining: sypIncomeTotal + convertedSYP - sypExpensesTotal.
  final int walletSYP;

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
