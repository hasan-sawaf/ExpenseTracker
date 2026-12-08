import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:uuid/uuid.dart';

/// Offline-first [TransactionRepository] backed by per-account encrypted Hive
/// boxes ([AccountHiveStorage]) and the coalesced FIFO [OfflineSyncEngine].
///
/// - **Reads**: stream instantaneously from the active user's Hive box (`0ms`
///   offline or online, strictly isolated by UID).
/// - **Writes**: persist atomically to the active user's Hive cache, enqueue a
///   coalesced cloud sync op, and return immediately — never hanging offline.
///   When Wi-Fi / internet is active or restored, [OfflineSyncEngine] uploads
///   all queued changes to Cloud Firestore automatically.
class OfflineFirstTransactionRepository implements TransactionRepository {
  OfflineFirstTransactionRepository({
    required this.storage,
    required this.syncEngine,
    required this.currentUserId,
    this.uuid = const Uuid(),
  });

  final AccountHiveStorage storage;
  final OfflineSyncEngine syncEngine;
  final String Function() currentUserId;
  final Uuid uuid;

  String _requireActiveUid() {
    final uid = currentUserId().trim();
    if (uid.isEmpty || storage.activeUid != uid || !storage.hasOpenScope) {
      throw const SessionMismatchException(
        'Sign in required to access your local vault.',
      );
    }
    return uid;
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() {
    final uid = currentUserId().trim();
    if (uid.isEmpty || storage.activeUid != uid) {
      return Stream.value(const []);
    }
    return storage.watchTransactions(uid);
  }

  @override
  Future<List<TransactionEntity>> getTransactions() async {
    final uid = _requireActiveUid();
    return storage.readTransactions(uid);
  }

  @override
  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) {
    final startUtc = startInclusive.toUtc();
    final endUtc = endExclusive.toUtc();
    return watchTransactions().map(
      (list) => list
          .where(
            (tx) =>
                !tx.date.toUtc().isBefore(startUtc) &&
                tx.date.toUtc().isBefore(endUtc),
          )
          .toList(),
    );
  }

  @override
  Future<TransactionEntity> createTransaction(
    TransactionEntity transaction,
  ) async {
    final uid = _requireActiveUid();
    final now = DateTime.now().toUtc();
    final isUsdIncome = transaction.type == TransactionType.income &&
        transaction.currency == CurrencyCode.usd;

    final conversions = isUsdIncome
        ? transaction.conversions
            .map((c) => c.id.isEmpty ? c.copyWith(id: uuid.v4()) : c)
            .toList()
        : const <ConversionEntity>[];

    final created = transaction.copyWith(
      id: transaction.id.isEmpty ? uuid.v4() : transaction.id,
      title: transaction.isExpense ? transaction.title.trim() : '',
      category: () =>
          transaction.isExpense ? null : transaction.incomeCategory,
      notes: transaction.notes.trim(),
      conversions: conversions,
      createdAt: transaction.createdAt ?? now,
      updatedAt: now,
    );

    await storage.putTransaction(uid, created);
    await syncEngine.enqueueTransactionUpsert(
      uid: uid,
      transaction: created,
      hadCloudCopy: false,
    );
    return created;
  }

  @override
  Future<TransactionEntity> updateTransaction(
    TransactionEntity transaction,
  ) async {
    final uid = _requireActiveUid();
    final existing = storage.readTransactionById(uid, transaction.id);
    if (existing == null) {
      throw const NotFoundException('Transaction not found');
    }

    final isUsdIncome = transaction.type == TransactionType.income &&
        transaction.currency == CurrencyCode.usd;

    final updated = transaction.copyWith(
      title: transaction.isExpense ? transaction.title.trim() : '',
      category: () =>
          transaction.isExpense ? null : transaction.incomeCategory,
      notes: transaction.notes.trim(),
      conversions: isUsdIncome ? existing.conversions : const [],
      createdAt: existing.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );

    await storage.putTransaction(uid, updated);
    await syncEngine.enqueueTransactionUpsert(
      uid: uid,
      transaction: updated,
      hadCloudCopy: true,
    );
    return updated;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final uid = _requireActiveUid();
    await storage.deleteTransaction(uid, id);
    await syncEngine.enqueueTransactionDelete(
      uid: uid,
      transactionId: id,
    );
  }

  @override
  Future<TransactionEntity> addIncomeConversion({
    required String transactionId,
    required ConversionEntity conversion,
  }) async {
    final uid = _requireActiveUid();
    final current = storage.readTransactionById(uid, transactionId);
    if (current == null) {
      throw const NotFoundException('Transaction not found');
    }
    if (!current.isUsdIncome) {
      throw const ValidationException(
        'Conversions are only supported on USD income entries.',
      );
    }
    if (current.convertedUSD + conversion.usdAmount >
        current.amount + AppConstants.conversionTolerance) {
      throw ValidationException(
        'Cannot convert ${AppFormatters.formatUsd(conversion.usdAmount)}. '
        'Remaining unconverted balance is ${AppFormatters.formatUsd(current.remainingUSD)}',
      );
    }

    final entry = conversion.id.isEmpty
        ? conversion.copyWith(id: uuid.v4())
        : conversion;

    final updated = current.copyWith(
      title: '',
      category: () => current.incomeCategory,
      conversions: [...current.conversions, entry],
      updatedAt: DateTime.now().toUtc(),
    );

    await storage.putTransaction(uid, updated);
    await syncEngine.enqueueTransactionUpsert(
      uid: uid,
      transaction: updated,
      hadCloudCopy: true,
    );
    return updated;
  }

  @override
  Future<TransactionEntity> deleteIncomeConversion({
    required String transactionId,
    required String conversionId,
  }) async {
    final uid = _requireActiveUid();
    final current = storage.readTransactionById(uid, transactionId);
    if (current == null) {
      throw const NotFoundException('Transaction not found');
    }

    final updated = current.copyWith(
      title: '',
      category: () => current.incomeCategory,
      conversions:
          current.conversions.where((c) => c.id != conversionId).toList(),
      updatedAt: DateTime.now().toUtc(),
    );

    await storage.putTransaction(uid, updated);
    await syncEngine.enqueueTransactionUpsert(
      uid: uid,
      transaction: updated,
      hadCloudCopy: true,
    );
    return updated;
  }
}
