import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/dataconnect_generated/expense_tracker.dart'
    as dc;
import 'package:expense_tracker/features/transactions/data/datasources/transaction_remote_datasource.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:firebase_data_connect/firebase_data_connect.dart' as fdc;

/// Firebase Data Connect (SQL Connect / PostgreSQL) implementation of [TransactionRemoteDataSource].
///
/// Uses the generated [dc.ExpenseTrackerConnector] with `@refresh` real-time subscriptions,
/// `@auth(level: USER_ANON)` row-level security, and resilient `Known`/`Unknown` enum handling.
class DataConnectTransactionDataSource implements TransactionRemoteDataSource {
  DataConnectTransactionDataSource({dc.ExpenseTrackerConnector? connector})
      : _connector = connector ?? dc.ExpenseTrackerConnector.instance;

  final dc.ExpenseTrackerConnector _connector;

  @override
  Stream<List<TransactionEntity>> watchTransactions() {
    return _connector
        .listMyTransactions()
        .ref()
        .subscribe()
        .map(
          (result) =>
              result.data.transactions.map(_mapListTransaction).toList(),
        );
  }

  @override
  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) {
    return _connector
        .listMyTransactionsInRange(
          startDate: _toDcTimestamp(startInclusive),
          endDate: _toDcTimestamp(endExclusive),
        )
        .ref()
        .subscribe()
        .map(
          (result) =>
              result.data.transactions.map(_mapRangeTransaction).toList(),
        );
  }

  @override
  Future<TransactionEntity> createTransaction(
    TransactionEntity transaction,
  ) async {
    try {
      final result = await _connector
          .createTransaction(
            title: transaction.title,
            type: _toDcType(transaction.type),
            amount: transaction.amount,
            currency: _toDcCurrency(transaction.currency),
            exchangeRate: transaction.exchangeRate,
            amountUsd: transaction.amountUSD,
            amountSyp: transaction.amountSYP,
            category: _toDcCategory(transaction.category),
            date: _toDcTimestamp(transaction.date),
            notes: transaction.notes,
          )
          .execute();

      final newId = result.data.transaction_insert.id;
      final savedConversions = <ConversionEntity>[];

      for (final conv in transaction.conversions) {
        final convRes = await _connector
            .addIncomeConversion(
              transactionId: newId,
              usdAmount: conv.usdAmount,
              exchangeRate: conv.exchangeRate,
              sypAmount: BigInt.from(conv.sypAmount),
              date: _toDcTimestamp(conv.date),
              notes: conv.notes,
            )
            .execute();

        savedConversions.add(
          conv.copyWith(id: convRes.data.incomeConversion_insert.id),
        );
      }

      return transaction.copyWith(
        id: newId,
        conversions: savedConversions,
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      );
    } catch (e) {
      throw FirestoreDataException('Failed to create transaction: $e');
    }
  }

  @override
  Future<TransactionEntity> updateTransaction(
    TransactionEntity transaction,
  ) async {
    try {
      await _connector
          .updateTransaction(
            id: transaction.id,
            title: transaction.title,
            type: _toDcType(transaction.type),
            amount: transaction.amount,
            currency: _toDcCurrency(transaction.currency),
            exchangeRate: transaction.exchangeRate,
            amountUsd: transaction.amountUSD,
            amountSyp: transaction.amountSYP,
            category: _toDcCategory(transaction.category),
            date: _toDcTimestamp(transaction.date),
            notes: transaction.notes,
          )
          .execute();

      return transaction.copyWith(updatedAt: DateTime.now().toUtc());
    } catch (e) {
      throw FirestoreDataException('Failed to update transaction: $e');
    }
  }

  @override
  Future<void> deleteTransaction(String id) async {
    try {
      await _connector.deleteTransaction(id: id).execute();
    } catch (e) {
      throw FirestoreDataException('Failed to delete transaction: $e');
    }
  }

  @override
  Future<TransactionEntity> addIncomeConversion({
    required String transactionId,
    required ConversionEntity conversion,
  }) async {
    try {
      await _connector
          .addIncomeConversion(
            transactionId: transactionId,
            usdAmount: conversion.usdAmount,
            exchangeRate: conversion.exchangeRate,
            sypAmount: BigInt.from(conversion.sypAmount),
            date: _toDcTimestamp(conversion.date),
            notes: conversion.notes,
          )
          .execute();

      return await _fetchTransactionOrThrow(transactionId);
    } on AppException {
      rethrow;
    } catch (e) {
      throw FirestoreDataException('Failed to record conversion: $e');
    }
  }

  @override
  Future<TransactionEntity> deleteIncomeConversion({
    required String transactionId,
    required String conversionId,
  }) async {
    try {
      await _connector.deleteIncomeConversion(id: conversionId).execute();
      return await _fetchTransactionOrThrow(transactionId);
    } on AppException {
      rethrow;
    } catch (e) {
      throw FirestoreDataException('Failed to delete conversion: $e');
    }
  }

  /// Syncs user preferences (daily exchange rate + display currency) to the `User` table.
  Future<void> syncUserProfile({
    String? displayName,
    required double defaultDailyRate,
    required String displayCurrency,
  }) async {
    try {
      final builder = _connector.upsertUserProfile(
        defaultDailyRate: defaultDailyRate,
        displayCurrency: displayCurrency,
      );
      if (displayName != null) {
        builder.displayName(displayName);
      }
      await builder.execute();
    } catch (_) {
      // Non-fatal preference sync failure; local SharedPreferences remains authoritative offline.
    }
  }

  Future<TransactionEntity> _fetchTransactionOrThrow(String id) async {
    final res = await _connector.getTransactionById(id: id).execute();
    if (res.data.transactions.isEmpty) {
      throw const NotFoundException('Transaction not found');
    }
    return _mapSingleTransaction(res.data.transactions.first);
  }

  // ---------------------------------------------------------------------------
  // Resilient Mappers (Generated Data Connect DTOs <-> Pure Domain Entities)
  // ---------------------------------------------------------------------------

  static fdc.Timestamp _toDcTimestamp(DateTime dt) =>
      fdc.Timestamp.fromJson(dt.toUtc().toIso8601String());

  static dc.TransactionType _toDcType(TransactionType type) =>
      type == TransactionType.income
          ? dc.TransactionType.INCOME
          : dc.TransactionType.EXPENSE;

  static TransactionType _fromDcType(dc.EnumValue<dc.TransactionType> ev) {
    return switch (ev) {
      dc.Known(value: dc.TransactionType.INCOME) => TransactionType.income,
      dc.Known(value: dc.TransactionType.EXPENSE) => TransactionType.expense,
      dc.Unknown(:final stringValue) =>
        TransactionType.fromValue(stringValue.toLowerCase()),
    };
  }

  static dc.CurrencyCode _toDcCurrency(CurrencyCode code) =>
      code == CurrencyCode.syp ? dc.CurrencyCode.SYP : dc.CurrencyCode.USD;

  static CurrencyCode _fromDcCurrency(dc.EnumValue<dc.CurrencyCode> ev) {
    return switch (ev) {
      dc.Known(value: dc.CurrencyCode.SYP) => CurrencyCode.syp,
      dc.Known(value: dc.CurrencyCode.USD) => CurrencyCode.usd,
      dc.Unknown(:final stringValue) => CurrencyCode.fromValue(stringValue),
    };
  }

  static dc.TransactionCategory _toDcCategory(TransactionCategory cat) {
    return switch (cat) {
      TransactionCategory.food => dc.TransactionCategory.FOOD,
      TransactionCategory.transport => dc.TransactionCategory.TRANSPORT,
      TransactionCategory.utilities => dc.TransactionCategory.UTILITIES,
      TransactionCategory.entertainment => dc.TransactionCategory.ENTERTAINMENT,
      TransactionCategory.shopping => dc.TransactionCategory.SHOPPING,
      TransactionCategory.health => dc.TransactionCategory.HEALTH,
      TransactionCategory.education => dc.TransactionCategory.EDUCATION,
      TransactionCategory.salary => dc.TransactionCategory.SALARY,
      TransactionCategory.freelance => dc.TransactionCategory.FREELANCE,
      TransactionCategory.business => dc.TransactionCategory.BUSINESS,
      TransactionCategory.gift => dc.TransactionCategory.GIFT,
      TransactionCategory.investment => dc.TransactionCategory.INVESTMENT,
      TransactionCategory.other => dc.TransactionCategory.OTHER,
    };
  }

  static TransactionCategory _fromDcCategory(
    dc.EnumValue<dc.TransactionCategory> ev,
  ) {
    return switch (ev) {
      dc.Known(:final value) => TransactionCategory.fromValue(value.name),
      dc.Unknown(:final stringValue) =>
        TransactionCategory.fromValue(stringValue),
    };
  }

  static TransactionEntity _mapListTransaction(
    dc.ListMyTransactionsTransactions row,
  ) {
    return TransactionEntity(
      id: row.id,
      title: row.title,
      type: _fromDcType(row.type),
      amount: row.amount,
      currency: _fromDcCurrency(row.currency),
      exchangeRate: row.exchangeRate,
      amountUSD: row.amountUsd,
      amountSYP: row.amountSyp,
      category: _fromDcCategory(row.category),
      date: row.date.toDateTime().toUtc(),
      notes: row.notes,
      createdAt: row.createdAt.toDateTime().toUtc(),
      updatedAt: row.updatedAt.toDateTime().toUtc(),
      conversions: row.conversions
          .map(
            (c) => ConversionEntity(
              id: c.id,
              usdAmount: c.usdAmount,
              exchangeRate: c.exchangeRate,
              sypAmount: c.sypAmount.toInt(),
              date: c.date.toDateTime().toUtc(),
              notes: c.notes,
            ),
          )
          .toList(),
    );
  }

  static TransactionEntity _mapRangeTransaction(
    dc.ListMyTransactionsInRangeTransactions row,
  ) {
    return TransactionEntity(
      id: row.id,
      title: row.title,
      type: _fromDcType(row.type),
      amount: row.amount,
      currency: _fromDcCurrency(row.currency),
      exchangeRate: row.exchangeRate,
      amountUSD: row.amountUsd,
      amountSYP: row.amountSyp,
      category: _fromDcCategory(row.category),
      date: row.date.toDateTime().toUtc(),
      notes: row.notes,
      createdAt: row.createdAt.toDateTime().toUtc(),
      updatedAt: row.updatedAt.toDateTime().toUtc(),
      conversions: row.conversions
          .map(
            (c) => ConversionEntity(
              id: c.id,
              usdAmount: c.usdAmount,
              exchangeRate: c.exchangeRate,
              sypAmount: c.sypAmount.toInt(),
              date: c.date.toDateTime().toUtc(),
              notes: c.notes,
            ),
          )
          .toList(),
    );
  }

  static TransactionEntity _mapSingleTransaction(
    dc.GetTransactionByIdTransactions row,
  ) {
    return TransactionEntity(
      id: row.id,
      title: row.title,
      type: _fromDcType(row.type),
      amount: row.amount,
      currency: _fromDcCurrency(row.currency),
      exchangeRate: row.exchangeRate,
      amountUSD: row.amountUsd,
      amountSYP: row.amountSyp,
      category: _fromDcCategory(row.category),
      date: row.date.toDateTime().toUtc(),
      notes: row.notes,
      createdAt: row.createdAt.toDateTime().toUtc(),
      updatedAt: row.updatedAt.toDateTime().toUtc(),
      conversions: row.conversions
          .map(
            (c) => ConversionEntity(
              id: c.id,
              usdAmount: c.usdAmount,
              exchangeRate: c.exchangeRate,
              sypAmount: c.sypAmount.toInt(),
              date: c.date.toDateTime().toUtc(),
              notes: c.notes,
            ),
          )
          .toList(),
    );
  }
}
