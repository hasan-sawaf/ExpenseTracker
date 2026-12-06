import 'package:expense_tracker/features/transactions/data/datasources/transaction_remote_datasource.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/repositories/transaction_repository.dart';

/// Concrete Data-layer implementation of [TransactionRepository].
class TransactionRepositoryImpl implements TransactionRepository {
  const TransactionRepositoryImpl(this._remoteDataSource);

  final TransactionRemoteDataSource _remoteDataSource;

  @override
  Stream<List<TransactionEntity>> watchTransactions() =>
      _remoteDataSource.watchTransactions();

  @override
  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) {
    return _remoteDataSource.watchTransactionsInRange(
      startInclusive: startInclusive,
      endExclusive: endExclusive,
    );
  }

  @override
  Future<TransactionEntity> createTransaction(TransactionEntity transaction) =>
      _remoteDataSource.createTransaction(transaction);

  @override
  Future<TransactionEntity> updateTransaction(TransactionEntity transaction) =>
      _remoteDataSource.updateTransaction(transaction);

  @override
  Future<void> deleteTransaction(String id) =>
      _remoteDataSource.deleteTransaction(id);

  @override
  Future<TransactionEntity> addIncomeConversion({
    required String transactionId,
    required ConversionEntity conversion,
  }) {
    return _remoteDataSource.addIncomeConversion(
      transactionId: transactionId,
      conversion: conversion,
    );
  }

  @override
  Future<TransactionEntity> deleteIncomeConversion({
    required String transactionId,
    required String conversionId,
  }) {
    return _remoteDataSource.deleteIncomeConversion(
      transactionId: transactionId,
      conversionId: conversionId,
    );
  }
}
