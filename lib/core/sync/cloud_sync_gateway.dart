import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';

/// Pure cloud-network transport contract used by [OfflineSyncEngine].
///
/// Every method accepts an explicit [uid] so background sync operations can
/// never accidentally target a different user during account switches.
abstract interface class CloudSyncGateway {
  Stream<List<TransactionEntity>> watchTransactionsForUid(String uid);

  Future<void> upsertFullTransaction({
    required String uid,
    required TransactionEntity transaction,
  });

  Future<void> deleteTransactionForUid({
    required String uid,
    required String transactionId,
  });

  Future<void> upsertUserProfileForUid({
    required String uid,
    String? displayName,
    String? email,
    double? defaultDailyRate,
    bool isInitialCreate = false,
  });

  Future<double?> fetchUserDailyRate(String uid);

  Stream<double?> watchUserDailyRate(String uid);

  void resetSessionState();
}
