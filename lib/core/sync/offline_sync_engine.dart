import 'dart:async';

import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/core/storage/transaction_hive_codec.dart';
import 'package:expense_tracker/core/sync/cloud_sync_gateway.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/sync/sync_operation.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

/// User-facing synchronization state for the currently active account.
enum SyncStatus {
  idle,
  synced,
  syncing,
  offline,
  pending,
  error,
}

/// Deterministic offline-first sync engine for the active account.
///
/// Responsibilities:
/// 1. Enqueue coalesced, crash-safe mutations into the active user's encrypted
///    Hive outbox (`outbox_<uidHash>`).
/// 2. Automatically drain the outbox FIFO to [CloudSyncGateway] whenever Wi-Fi
///    or mobile connectivity is available / restored, app resumes, or user taps
///    Sync Now.
/// 3. Subscribe to live cloud snapshots while online and reconcile remote docs
///    into `tx_<uidHash>` without ever overwriting locally pending mutations.
/// 4. Enforce strict multi-account isolation via `sessionEpoch` + `uid` checks
///    before every single upload or cache reconciliation step.
class OfflineSyncEngine extends GetxController with WidgetsBindingObserver {
  OfflineSyncEngine({
    required this.storage,
    required this.connectivity,
    this.cloudGateway,
    this.verifyAuthUid,
    this.onRemoteDailyRateFetched,
    this.uuid = const Uuid(),
    this.observeLifecycle = true,
  });

  final AccountHiveStorage storage;
  final ConnectivityMonitor connectivity;
  final CloudSyncGateway? cloudGateway;
  final bool Function(String uid)? verifyAuthUid;
  final Future<void> Function(String uid, double rate)? onRemoteDailyRateFetched;
  final Uuid uuid;
  final bool observeLifecycle;

  final Rx<SyncStatus> status = SyncStatus.idle.obs;
  final RxInt pendingCount = 0.obs;
  final Rxn<DateTime> lastSyncedAt = Rxn<DateTime>();
  final RxnString lastSyncError = RxnString();

  /// True only during the initial cloud hydration right after signing into a
  /// cloud account with an empty local Hive cache (triggers shimmer skeletons).
  final RxBool isInitialCloudLoading = false.obs;

  String? _activeUid;
  int _sessionEpoch = 0;
  bool _isSyncing = false;
  bool _syncRequestedWhileBusy = false;
  bool _profileHydratedForSession = false;

  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<List<TransactionEntity>>? _remoteSnapshotSub;
  StreamSubscription<double?>? _remoteProfileSub;
  Timer? _retryTimer;
  Timer? _initialLoadTimer;

  static const List<Duration> _retryDelays = [
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
  ];

  bool get isCloudSyncEnabled => cloudGateway != null;
  bool get isOnline => connectivity.isOnline.value;
  bool get hasPendingChanges => pendingCount.value > 0;
  String? get activeUid => _activeUid;

  @override
  void onInit() {
    super.onInit();
    if (observeLifecycle) {
      WidgetsBinding.instance.addObserver(this);
    }
    _connectivitySub = connectivity.onStatusChanged.listen((online) {
      _handleConnectivityChanged(online);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _activeUid != null &&
        isCloudSyncEnabled &&
        isOnline) {
      unawaited(syncNow());
    }
  }

  /// Attaches the sync engine exclusively to [uid] for [sessionEpoch].
  ///
  /// Must be called ONLY after [AccountHiveStorage.openForUser] completes.
  void startForUser({
    required String uid,
    required int sessionEpoch,
    required bool isCloudAccount,
  }) {
    _cancelRemoteAndTimers();
    _activeUid = uid;
    _sessionEpoch = sessionEpoch;
    _isSyncing = false;
    _syncRequestedWhileBusy = false;
    _profileHydratedForSession = false;
    lastSyncError.value = null;

    lastSyncedAt.value = storage.readLastSyncedAt(uid);
    _refreshPendingCount(uid);

    if (!isCloudAccount || !isCloudSyncEnabled) {
      isInitialCloudLoading.value = false;
      status.value = SyncStatus.idle;
      return;
    }

    if (isOnline) {
      final hasLocalCache = storage.readTransactions(uid).isNotEmpty ||
          lastSyncedAt.value != null;
      if (!hasLocalCache) {
        isInitialCloudLoading.value = true;
        _initialLoadTimer?.cancel();
        _initialLoadTimer = Timer(const Duration(seconds: 4), () {
          if (_sessionEpoch == sessionEpoch) {
            isInitialCloudLoading.value = false;
          }
        });
      } else {
        isInitialCloudLoading.value = false;
      }
      _attachRemoteListener(uid, sessionEpoch);
      unawaited(syncNow());
    } else {
      isInitialCloudLoading.value = false;
      status.value = SyncStatus.offline;
    }
  }

  /// Deterministically stops all remote listeners, retry timers, and in-flight
  /// sync work for the outgoing account and clears all reactive indicators.
  Future<void> stopAndDetach() async {
    _sessionEpoch++;
    _activeUid = null;
    _isSyncing = false;
    _syncRequestedWhileBusy = false;
    _profileHydratedForSession = false;

    await _cancelRemoteAndTimers();
    cloudGateway?.resetSessionState();

    pendingCount.value = 0;
    lastSyncedAt.value = null;
    lastSyncError.value = null;
    isInitialCloudLoading.value = false;
    status.value = SyncStatus.idle;
  }

  // ---------------------------------------------------------------------------
  // Outbox Enqueue (Coalesced & Crash-Safe)
  // ---------------------------------------------------------------------------

  Future<void> enqueueTransactionUpsert({
    required String uid,
    required TransactionEntity transaction,
    required bool hadCloudCopy,
  }) async {
    if (!isCloudSyncEnabled) return;
    _assertActiveUid(uid);

    final existing = _readSortedOutbox(uid);
    SyncOperation? priorUpsert;
    final obsoleteIds = <String>[];

    for (final op in existing) {
      if (op.entityId == transaction.id &&
          (op.type == SyncOperationType.upsertTransaction ||
              op.type == SyncOperationType.deleteTransaction)) {
        if (op.type == SyncOperationType.upsertTransaction &&
            priorUpsert == null) {
          priorUpsert = op;
        } else {
          obsoleteIds.add(op.id);
        }
      }
    }

    if (obsoleteIds.isNotEmpty) {
      await storage.deleteOutboxEntries(uid, obsoleteIds);
    }

    final seq = await storage.nextOutboxSequence(uid);
    final payload = TransactionHiveCodec.toMap(transaction);

    final op = priorUpsert != null
        ? priorUpsert.copyWith(
            type: SyncOperationType.upsertTransaction,
            payload: payload,
            sequence: seq,
            hadCloudCopy: priorUpsert.hadCloudCopy || hadCloudCopy,
            retryCount: 0,
            lastError: () => null,
          )
        : SyncOperation(
            id: uuid.v4(),
            uid: uid,
            type: SyncOperationType.upsertTransaction,
            entityId: transaction.id,
            payload: payload,
            createdAt: DateTime.now().toUtc(),
            sequence: seq,
            hadCloudCopy: hadCloudCopy,
          );

    await storage.putOutboxEntry(uid, op.id, op.toMap());
    _refreshPendingCount(uid);
    _updateIdleOrOfflineStatus();
    _triggerSyncIfOnline();
  }

  Future<void> enqueueTransactionDelete({
    required String uid,
    required String transactionId,
  }) async {
    if (!isCloudSyncEnabled) return;
    _assertActiveUid(uid);

    final existing = _readSortedOutbox(uid);
    var neverSyncedToCloud = false;
    final toRemove = <String>[];

    for (final op in existing) {
      if (op.entityId == transactionId &&
          (op.type == SyncOperationType.upsertTransaction ||
              op.type == SyncOperationType.deleteTransaction)) {
        if (op.type == SyncOperationType.upsertTransaction &&
            !op.hadCloudCopy) {
          neverSyncedToCloud = true;
        }
        toRemove.add(op.id);
      }
    }

    if (toRemove.isNotEmpty) {
      await storage.deleteOutboxEntries(uid, toRemove);
    }

    // Created offline and deleted offline before ever uploading -> zero cloud op needed!
    if (neverSyncedToCloud) {
      _refreshPendingCount(uid);
      _updateIdleOrOfflineStatus();
      return;
    }

    final seq = await storage.nextOutboxSequence(uid);
    final op = SyncOperation(
      id: uuid.v4(),
      uid: uid,
      type: SyncOperationType.deleteTransaction,
      entityId: transactionId,
      payload: const <String, dynamic>{},
      createdAt: DateTime.now().toUtc(),
      sequence: seq,
      hadCloudCopy: true,
    );

    await storage.putOutboxEntry(uid, op.id, op.toMap());
    _refreshPendingCount(uid);
    _updateIdleOrOfflineStatus();
    _triggerSyncIfOnline();
  }

  Future<void> enqueueProfileRateUpdate({
    required String uid,
    required double dailyRate,
  }) async {
    if (!isCloudSyncEnabled) return;
    _assertActiveUid(uid);

    final existing = _readSortedOutbox(uid);
    final oldProfileOps = existing
        .where((op) => op.type == SyncOperationType.upsertUserProfile)
        .map((op) => op.id)
        .toList();
    if (oldProfileOps.isNotEmpty) {
      await storage.deleteOutboxEntries(uid, oldProfileOps);
    }

    final seq = await storage.nextOutboxSequence(uid);
    final op = SyncOperation(
      id: uuid.v4(),
      uid: uid,
      type: SyncOperationType.upsertUserProfile,
      entityId: 'profile',
      payload: <String, dynamic>{'defaultDailyRate': dailyRate},
      createdAt: DateTime.now().toUtc(),
      sequence: seq,
      hadCloudCopy: true,
    );

    await storage.putOutboxEntry(uid, op.id, op.toMap());
    _refreshPendingCount(uid);
    _updateIdleOrOfflineStatus();
    _triggerSyncIfOnline();
  }

  // ---------------------------------------------------------------------------
  // FIFO Push Drain & Cloud Pull Reconciliation
  // ---------------------------------------------------------------------------

  /// Flushes all pending outbox operations for the currently active user,
  /// re-attaches live cloud listeners for a fresh remote snapshot, and
  /// re-hydrates the remote daily rate if no local rate update is queued.
  ///
  /// Returns `true` when cloud sync ran online, or `false` when offline / local-only.
  Future<bool> forceRefresh() async {
    final uid = _activeUid;
    final epoch = _sessionEpoch;
    final gateway = cloudGateway;

    if (uid == null || gateway == null) return false;
    if (!isOnline) {
      status.value = SyncStatus.offline;
      return false;
    }
    if (!_isAuthorizedSession(uid, epoch)) return false;

    _profileHydratedForSession = false;
    _attachRemoteListener(uid, epoch);
    await syncNow();
    return _isAuthorizedSession(uid, epoch) && isOnline;
  }

  /// Flushes all pending outbox operations for the currently active user and
  /// ensures the live cloud listener is attached.
  Future<void> syncNow() async {
    final uid = _activeUid;
    final epoch = _sessionEpoch;
    final gateway = cloudGateway;

    if (uid == null || gateway == null) return;
    if (!isOnline) {
      status.value = SyncStatus.offline;
      return;
    }
    if (!_isAuthorizedSession(uid, epoch)) return;

    if (_isSyncing) {
      _syncRequestedWhileBusy = true;
      return;
    }

    _isSyncing = true;
    _retryTimer?.cancel();
    _retryTimer = null;

    try {
      final ops = _readSortedOutbox(uid);
      if (ops.isNotEmpty) {
        status.value = SyncStatus.syncing;
        lastSyncError.value = null;
      }

      for (final op in ops) {
        // Re-verify session ownership & connectivity before EVERY upload!
        if (!_isAuthorizedSession(uid, epoch) || !isOnline) {
          if (_isAuthorizedSession(uid, epoch) && !isOnline) {
            status.value = SyncStatus.offline;
          }
          return;
        }
        if (op.uid != uid) {
          // Defensive: never upload an op whose owner mismatches the active UID.
          await storage.deleteOutboxEntries(uid, [op.id]);
          continue;
        }

        try {
          await _executeOperation(gateway, uid, op);

          // Confirm session didn't change while awaiting the network call.
          if (!_isAuthorizedSession(uid, epoch)) return;
          await storage.deleteOutboxEntries(uid, [op.id]);
          _refreshPendingCount(uid);
        } catch (e) {
          if (!_isAuthorizedSession(uid, epoch)) return;

          if (_isIdempotentNotFoundOnDelete(op, e)) {
            await storage.deleteOutboxEntries(uid, [op.id]);
            _refreshPendingCount(uid);
            continue;
          }

          final nextRetry = op.retryCount + 1;
          await storage.putOutboxEntry(
            uid,
            op.id,
            op
                .copyWith(
                  retryCount: nextRetry,
                  lastError: () => e.toString(),
                )
                .toMap(),
          );
          _refreshPendingCount(uid);
          lastSyncError.value = e.toString();
          status.value = (!isOnline || _isNetworkUnavailableError(e))
              ? SyncStatus.offline
              : SyncStatus.error;
          _scheduleRetry(uid, epoch, nextRetry);
          return;
        }
      }

      if (!_isAuthorizedSession(uid, epoch)) return;

      var reachedServer = ops.isNotEmpty;

      // Hydrate cloud daily rate once per session if no local rate update is queued.
      if (!_profileHydratedForSession && !_hasPendingProfileOp(uid)) {
        _profileHydratedForSession = true;
        try {
          final remoteRate = await gateway.fetchUserDailyRate(uid);
          reachedServer = true;
          if (_isAuthorizedSession(uid, epoch) &&
              remoteRate != null &&
              remoteRate > 0 &&
              !_hasPendingProfileOp(uid)) {
            await onRemoteDailyRateFetched?.call(uid, remoteRate);
          }
        } catch (e) {
          // Non-fatal: local rate remains authoritative offline.
          _profileHydratedForSession = false;
          if (!reachedServer && _isNetworkUnavailableError(e)) {
            if (_isAuthorizedSession(uid, epoch)) {
              status.value = SyncStatus.offline;
              if (_remoteSnapshotSub == null) {
                _attachRemoteListener(uid, epoch);
              }
            }
            return;
          }
        }
      }

      if (!_isAuthorizedSession(uid, epoch)) return;

      final now = DateTime.now().toUtc();
      await storage.saveLastSyncedAt(uid, now);
      lastSyncedAt.value = now;
      lastSyncError.value = null;
      _refreshPendingCount(uid);
      status.value =
          pendingCount.value > 0 ? SyncStatus.pending : SyncStatus.synced;

      // Ensure real-time cloud listener is attached while online.
      if (_remoteSnapshotSub == null) {
        _attachRemoteListener(uid, epoch);
      }
    } finally {
      _isSyncing = false;
      if (_syncRequestedWhileBusy &&
          _activeUid == uid &&
          _sessionEpoch == epoch &&
          isOnline) {
        _syncRequestedWhileBusy = false;
        unawaited(syncNow());
      } else {
        _syncRequestedWhileBusy = false;
      }
    }
  }

  Future<void> _executeOperation(
    CloudSyncGateway gateway,
    String uid,
    SyncOperation op,
  ) async {
    switch (op.type) {
      case SyncOperationType.upsertTransaction:
        final tx = TransactionHiveCodec.fromMap(op.payload);
        await gateway.upsertFullTransaction(uid: uid, transaction: tx);
      case SyncOperationType.deleteTransaction:
        await gateway.deleteTransactionForUid(
          uid: uid,
          transactionId: op.entityId,
        );
      case SyncOperationType.upsertUserProfile:
        final rate = (op.payload['defaultDailyRate'] as num?)?.toDouble();
        await gateway.upsertUserProfileForUid(
          uid: uid,
          defaultDailyRate: rate,
        );
    }
  }

  void _attachRemoteListener(String uid, int epoch) {
    final gateway = cloudGateway;
    if (gateway == null || !_isAuthorizedSession(uid, epoch)) return;

    _remoteSnapshotSub?.cancel();
    _remoteSnapshotSub = gateway.watchTransactionsForUid(uid).listen(
      (cloudTransactions) async {
        if (!_isAuthorizedSession(uid, epoch)) return;
        try {
          final pendingEntityIds = _readSortedOutbox(uid)
              .where(
                (op) =>
                    op.type == SyncOperationType.upsertTransaction ||
                    op.type == SyncOperationType.deleteTransaction,
              )
              .map((op) => op.entityId)
              .toSet();

          await storage.reconcileCloudTransactions(
            expectedUid: uid,
            cloudTransactions: cloudTransactions,
            protectedPendingIds: pendingEntityIds,
          );

          if (!_isAuthorizedSession(uid, epoch)) return;
          _clearInitialCloudLoading();
          if (pendingEntityIds.isEmpty && !_isSyncing) {
            final now = DateTime.now().toUtc();
            await storage.saveLastSyncedAt(uid, now);
            lastSyncedAt.value = now;
            status.value = SyncStatus.synced;
          }
        } on SessionMismatchException {
          // Account switched mid-reconciliation; discard cleanly.
        } catch (e) {
          _clearInitialCloudLoading();
          debugPrint('Cloud snapshot reconcile warning: $e');
        }
      },
      onError: (Object err) {
        if (!_isAuthorizedSession(uid, epoch)) return;
        _clearInitialCloudLoading();
        debugPrint('Cloud snapshot stream error (offline cache active): $err');
        // Never disrupt local offline UI; mark status offline/error gracefully.
        if (!isOnline) {
          status.value = SyncStatus.offline;
        }
      },
    );

    _remoteProfileSub?.cancel();
    _remoteProfileSub = gateway.watchUserDailyRate(uid).listen(
      (remoteRate) async {
        if (!_isAuthorizedSession(uid, epoch)) return;
        if (remoteRate == null || remoteRate <= 0) return;
        if (_hasPendingProfileOp(uid)) return;
        try {
          await onRemoteDailyRateFetched?.call(uid, remoteRate);
        } catch (e) {
          debugPrint('Remote daily rate apply warning: $e');
        }
      },
      onError: (Object err) {
        debugPrint('Cloud profile rate stream warning: $err');
      },
    );
  }

  void _handleConnectivityChanged(bool online) {
    final uid = _activeUid;
    final epoch = _sessionEpoch;
    if (uid == null || !isCloudSyncEnabled) return;

    if (!online) {
      _retryTimer?.cancel();
      _retryTimer = null;
      _clearInitialCloudLoading();
      _remoteSnapshotSub?.cancel();
      _remoteSnapshotSub = null;
      _remoteProfileSub?.cancel();
      _remoteProfileSub = null;
      status.value = SyncStatus.offline;
      return;
    }

    // Connectivity restored (Wi-Fi / mobile data back)!
    // 1. Drain pending outbox FIRST, 2. Re-attach live remote snapshot stream.
    _attachRemoteListener(uid, epoch);
    unawaited(syncNow());
  }

  void _scheduleRetry(String uid, int epoch, int retryCount) {
    _retryTimer?.cancel();
    if (!isOnline || !_isAuthorizedSession(uid, epoch)) return;
    final idx = (retryCount - 1).clamp(0, _retryDelays.length - 1);
    _retryTimer = Timer(_retryDelays[idx], () {
      if (_isAuthorizedSession(uid, epoch) && isOnline) {
        unawaited(syncNow());
      }
    });
  }

  void _triggerSyncIfOnline() {
    if (isOnline && isCloudSyncEnabled && _activeUid != null) {
      unawaited(syncNow());
    }
  }

  void _updateIdleOrOfflineStatus() {
    if (!isCloudSyncEnabled || _activeUid == null) {
      status.value = SyncStatus.idle;
      return;
    }
    if (!isOnline) {
      status.value = SyncStatus.offline;
      return;
    }
    if (_isSyncing) {
      status.value = SyncStatus.syncing;
      return;
    }
    status.value =
        pendingCount.value > 0 ? SyncStatus.pending : SyncStatus.synced;
  }

  List<SyncOperation> _readSortedOutbox(String uid) {
    final ops = storage
        .readRawOutbox(uid)
        .map(SyncOperation.fromMap)
        .where((op) => op.id.isNotEmpty)
        .toList()
      ..sort((a, b) => a.sequence.compareTo(b.sequence));
    return ops;
  }

  bool _hasPendingProfileOp(String uid) {
    return _readSortedOutbox(uid)
        .any((op) => op.type == SyncOperationType.upsertUserProfile);
  }

  void _refreshPendingCount(String uid) {
    pendingCount.value = storage.readOutboxCount(uid);
  }

  bool _isAuthorizedSession(String uid, int epoch) {
    if (_activeUid != uid || _sessionEpoch != epoch) return false;
    if (storage.activeUid != uid || !storage.hasOpenScope) return false;
    if (verifyAuthUid != null && !verifyAuthUid!(uid)) return false;
    return true;
  }

  void _assertActiveUid(String uid) {
    if (storage.activeUid != uid || !storage.hasOpenScope) {
      throw const SessionMismatchException();
    }
  }

  bool _isIdempotentNotFoundOnDelete(SyncOperation op, Object error) {
    if (op.type != SyncOperationType.deleteTransaction) return false;
    if (error is NotFoundException) return true;
    if (error is FirestoreDataException && error.code == 'not-found') {
      return true;
    }
    return false;
  }

  bool _isNetworkUnavailableError(Object error) {
    if (error is TimeoutException) return true;
    if (error is FirestoreDataException) {
      return error.code == 'unavailable' ||
          error.code == 'deadline-exceeded';
    }
    return false;
  }

  void _clearInitialCloudLoading() {
    _initialLoadTimer?.cancel();
    _initialLoadTimer = null;
    if (isInitialCloudLoading.value) {
      isInitialCloudLoading.value = false;
    }
  }

  Future<void> _cancelRemoteAndTimers() async {
    _retryTimer?.cancel();
    _retryTimer = null;
    _initialLoadTimer?.cancel();
    _initialLoadTimer = null;
    final sub = _remoteSnapshotSub;
    _remoteSnapshotSub = null;
    await sub?.cancel();
    final profSub = _remoteProfileSub;
    _remoteProfileSub = null;
    await profSub?.cancel();
  }

  @override
  void onClose() {
    if (observeLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _retryTimer?.cancel();
    _initialLoadTimer?.cancel();
    _connectivitySub?.cancel();
    _remoteSnapshotSub?.cancel();
    _remoteProfileSub?.cancel();
    super.onClose();
  }
}
