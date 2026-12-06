import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';

/// Pure domain repository contract implemented by the Firebase Data layer.
abstract interface class TransactionRepository {
  /// Streams all transactions for the active user ordered by date descending.
  Stream<List<TransactionEntity>> watchTransactions();

  /// Streams transactions within a UTC date range `[startInclusive, endExclusive)`.
  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  });

  /// Creates a new expense or income transaction (optionally with initial conversions).
  Future<TransactionEntity> createTransaction(TransactionEntity transaction);

  /// Updates an existing transaction and persists recomputed dual-currency snapshots.
  Future<TransactionEntity> updateTransaction(TransactionEntity transaction);

  /// Deletes a transaction by ID.
  Future<void> deleteTransaction(String id);

  /// Atomically appends a USD -> SYP conversion after verifying balance cap.
  Future<TransactionEntity> addIncomeConversion({
    required String transactionId,
    required ConversionEntity conversion,
  });

  /// Atomically removes a recorded USD -> SYP conversion by [conversionId].
  Future<TransactionEntity> deleteIncomeConversion({
    required String transactionId,
    required String conversionId,
  });
}
