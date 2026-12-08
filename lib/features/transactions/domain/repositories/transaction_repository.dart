import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';

/// Pure domain repository contract implemented by the Cloud Firestore & Local Data layers.
abstract interface class TransactionRepository {
  /// Streams all transactions for the active user ordered by date descending.
  Stream<List<TransactionEntity>> watchTransactions();

  /// Returns a snapshot of all recorded transactions for the active user.
  Future<List<TransactionEntity>> getTransactions();

  /// Streams transactions within a UTC date range `[startInclusive, endExclusive)`.
  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  });

  /// Creates a new expense or income transaction (with optional USD -> SYP conversions).
  Future<TransactionEntity> createTransaction(TransactionEntity transaction);

  /// Updates an existing transaction in its native currency.
  Future<TransactionEntity> updateTransaction(TransactionEntity transaction);

  /// Deletes a transaction by ID.
  Future<void> deleteTransaction(String id);

  /// Atomically appends a USD -> SYP cash exchange after verifying remaining USD balance.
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
