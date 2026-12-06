import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Schema-versioned Map serializer for persisting [TransactionEntity] inside
/// per-account encrypted Hive boxes without code-generation lock-in.
///
/// Strictly enforces native-currency storage rules:
/// - Stores native `amount` + `currency` (`USD` or `SYP`) only (zero entry-time
///   `exchangeRate`, `amountUSD`, or `amountSYP` fields).
/// - Expenses store `title` and omit `category`.
/// - Incomes store `category` and omit `title`.
/// - USD incomes store `conversions`; all other entries store an empty list.
abstract final class TransactionHiveCodec {
  static const int currentSchemaVersion = 1;

  static Map<String, dynamic> toMap(TransactionEntity tx) {
    final isUsdIncome = tx.isUsdIncome;
    return <String, dynamic>{
      'v': currentSchemaVersion,
      'id': tx.id,
      'type': tx.type.value,
      if (tx.isExpense) 'title': tx.title.trim(),
      if (tx.isIncome) 'category': tx.incomeCategory.value,
      'amount': tx.amount,
      'currency': tx.currency.value,
      'date': tx.date.toUtc().toIso8601String(),
      'notes': tx.notes.trim(),
      if (tx.createdAt != null)
        'createdAt': tx.createdAt!.toUtc().toIso8601String(),
      if (tx.updatedAt != null)
        'updatedAt': tx.updatedAt!.toUtc().toIso8601String(),
      'conversions': isUsdIncome
          ? tx.conversions.map(conversionToMap).toList()
          : const <Map<String, dynamic>>[],
    };
  }

  static TransactionEntity fromMap(Map<dynamic, dynamic> raw) {
    final type = TransactionType.fromValue(raw['type'] as String?);
    final isExpense = type == TransactionType.expense;
    final currency = CurrencyCode.fromValue(raw['currency'] as String?);
    final isUsdIncome = !isExpense && currency == CurrencyCode.usd;

    final rawConvs = (raw['conversions'] as List<dynamic>?) ?? const [];
    final conversions = isUsdIncome
        ? rawConvs
            .whereType<Map<dynamic, dynamic>>()
            .map(conversionFromMap)
            .toList()
        : const <ConversionEntity>[];

    return TransactionEntity(
      id: (raw['id'] as String?) ?? '',
      title: isExpense ? ((raw['title'] as String?) ?? '') : '',
      type: type,
      amount: (raw['amount'] as num?)?.toDouble() ?? 0,
      currency: currency,
      category: isExpense
          ? null
          : TransactionCategory.fromValue(raw['category'] as String?),
      date: _parseIso(raw['date']) ?? DateTime.now().toUtc(),
      notes: (raw['notes'] as String?) ?? '',
      createdAt: _parseIso(raw['createdAt']),
      updatedAt: _parseIso(raw['updatedAt']),
      conversions: conversions,
    );
  }

  static Map<String, dynamic> conversionToMap(ConversionEntity c) =>
      <String, dynamic>{
        'id': c.id,
        'usdAmount': c.usdAmount,
        'exchangeRate': c.exchangeRate,
        'sypAmount': c.sypAmount,
        'date': c.date.toUtc().toIso8601String(),
        'notes': c.notes.trim(),
      };

  static ConversionEntity conversionFromMap(Map<dynamic, dynamic> raw) {
    return ConversionEntity(
      id: (raw['id'] as String?) ?? '',
      usdAmount: (raw['usdAmount'] as num?)?.toDouble() ?? 0,
      exchangeRate: (raw['exchangeRate'] as num?)?.toDouble() ??
          AppConstants.defaultExchangeRate,
      sypAmount: (raw['sypAmount'] as num?)?.toInt() ?? 0,
      date: _parseIso(raw['date']) ?? DateTime.now().toUtc(),
      notes: (raw['notes'] as String?) ?? '',
    );
  }

  static DateTime? _parseIso(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toUtc();
    }
    return null;
  }
}
