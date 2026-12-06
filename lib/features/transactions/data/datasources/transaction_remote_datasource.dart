import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';

/// Contract for remote persistence of transactions (implemented by Firebase Data Connect
/// and an offline/local in-memory fallback).
abstract interface class TransactionRemoteDataSource {
  Stream<List<TransactionEntity>> watchTransactions();

  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  });

  Future<TransactionEntity> createTransaction(TransactionEntity transaction);

  Future<TransactionEntity> updateTransaction(TransactionEntity transaction);

  Future<void> deleteTransaction(String id);

  Future<TransactionEntity> addIncomeConversion({
    required String transactionId,
    required ConversionEntity conversion,
  });

  Future<TransactionEntity> deleteIncomeConversion({
    required String transactionId,
    required String conversionId,
  });
}
