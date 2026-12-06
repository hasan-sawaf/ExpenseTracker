import 'package:equatable/equatable.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Unified domain entity for both expenses and incomes stored strictly in their
/// native currency ([amount] + [currency]).
///
/// - **Expenses**: carry a required [title] and `category == null`.
/// - **Incomes**: carry a required [category] (`salary`, `gift`, or `other`) and empty [title].
/// - **Currency Rule**: Every entry stores ONLY its native amount (`SYP` as fixed `SYP`,
///   `USD` as fixed `USD`) with NO entry-time exchange rate. Cross-currency valuation
///   always uses the app's current live rate via [valueInUsd] / [valueInSyp].
/// - **USD Income Cash Exchanges**: USD income entries may optionally record real-world
///   partial or full USD -> SYP exchanges in [conversions], each carrying the actual
///   exchange rate used so in-hand USD and SYP cash balances stay exact.
class TransactionEntity extends Equatable {
  const TransactionEntity({
    required this.id,
    this.title = '',
    required this.type,
    required this.amount,
    required this.currency,
    this.category,
    required this.date,
    this.notes = '',
    this.conversions = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final TransactionType type;

  /// Fixed amount in the transaction's native [currency].
  final double amount;
  final CurrencyCode currency;
  final TransactionCategory? category;
  final DateTime date;
  final String notes;
  final List<ConversionEntity> conversions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;
  bool get isUsdIncome =>
      type == TransactionType.income && currency == CurrencyCode.usd;

  /// Effective income category (only meaningful for incomes).
  TransactionCategory get incomeCategory =>
      category ?? TransactionCategory.other;

  double get convertedUSD => CurrencyCalculator.round2(
        conversions.fold<double>(0, (sum, c) => sum + c.usdAmount),
      );

  int get convertedSYP =>
      conversions.fold<int>(0, (sum, c) => sum + c.sypAmount);

  double get remainingUSD {
    final rem = amount - convertedUSD;
    return CurrencyCalculator.round2(rem < 0 ? 0 : rem);
  }

  int get conversionPercentage {
    if (amount <= 0) return 0;
    return ((convertedUSD / amount) * 100).round().clamp(0, 100);
  }

  /// Unrounded USD valuation at [currentRate] (for drift-free aggregation):
  /// - SYP entries: `amount / currentRate`.
  /// - USD entries without conversions: fixed `amount`.
  /// - USD incomes with recorded conversions: `remainingUSD + (convertedSYP / currentRate)`.
  double exactUsd(double currentRate) {
    final rate =
        currentRate > 0 ? currentRate : AppConstants.defaultExchangeRate;
    if (currency == CurrencyCode.syp) return amount / rate;
    if (isUsdIncome && conversions.isNotEmpty) {
      return remainingUSD + (convertedSYP / rate);
    }
    return amount;
  }

  /// Unrounded SYP valuation at [currentRate] (for drift-free aggregation):
  /// - SYP entries: fixed `amount`.
  /// - USD entries without conversions: `amount * currentRate`.
  /// - USD incomes with recorded conversions: `convertedSYP + (remainingUSD * currentRate)`.
  double exactSyp(double currentRate) {
    final rate =
        currentRate > 0 ? currentRate : AppConstants.defaultExchangeRate;
    if (currency == CurrencyCode.syp) return amount;
    if (isUsdIncome && conversions.isNotEmpty) {
      return convertedSYP + (remainingUSD * rate);
    }
    return amount * rate;
  }

  /// Rounded USD valuation using [currentRate] (SYP per 1 USD).
  double valueInUsd(double currentRate) =>
      CurrencyCalculator.round2(exactUsd(currentRate));

  /// Rounded SYP valuation using [currentRate] (SYP per 1 USD).
  int valueInSyp(double currentRate) => exactSyp(currentRate).round();

  TransactionEntity copyWith({
    String? id,
    String? title,
    TransactionType? type,
    double? amount,
    CurrencyCode? currency,
    TransactionCategory? Function()? category,
    DateTime? date,
    String? notes,
    List<ConversionEntity>? conversions,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransactionEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      category: category != null ? category() : this.category,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      conversions: conversions ?? this.conversions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        type,
        amount,
        currency,
        category,
        date,
        notes,
        conversions,
        createdAt,
        updatedAt,
      ];
}
