import 'package:equatable/equatable.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Unified domain entity for both expenses and incomes with dual-currency snapshots.
class TransactionEntity extends Equatable {
  const TransactionEntity({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.currency,
    required this.exchangeRate,
    required this.amountUSD,
    required this.amountSYP,
    required this.category,
    required this.date,
    this.notes = '',
    this.conversions = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final TransactionType type;
  final double amount;
  final CurrencyCode currency;
  final double exchangeRate;
  final double amountUSD;
  final double amountSYP;
  final TransactionCategory category;
  final DateTime date;
  final String notes;
  final List<ConversionEntity> conversions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;
  bool get isUsdIncome =>
      type == TransactionType.income && currency == CurrencyCode.usd;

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

  TransactionEntity copyWith({
    String? id,
    String? title,
    TransactionType? type,
    double? amount,
    CurrencyCode? currency,
    double? exchangeRate,
    double? amountUSD,
    double? amountSYP,
    TransactionCategory? category,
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
      exchangeRate: exchangeRate ?? this.exchangeRate,
      amountUSD: amountUSD ?? this.amountUSD,
      amountSYP: amountSYP ?? this.amountSYP,
      category: category ?? this.category,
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
        exchangeRate,
        amountUSD,
        amountSYP,
        category,
        date,
        notes,
        conversions,
        createdAt,
        updatedAt,
      ];
}
