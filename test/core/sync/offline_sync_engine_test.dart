import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/core/sync/cloud_sync_gateway.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/features/transactions/data/repositories/offline_first_transaction_repository.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockCloudGateway extends Mock implements CloudSyncGateway {}

class _MockConnectivity extends Mock implements Connectivity {}

Uint8List _testKeyFor(String uidHash) {
  final seed = utf8.encode(uidHash);
  return Uint8List.fromList(
    List<int>.generate(32, (i) => (seed[i % seed.length] + i * 7) & 0xFF),
  );
}

void main() {
  late Directory tempDir;
  late AccountHiveStorage storage;
  late StreamController<bool> netController;
  late ConnectivityMonitor connectivity;
  late _MockCloudGateway gateway;
  late StreamController<List<TransactionEntity>> cloudStream;
  late OfflineSyncEngine syncEngine;
  late OfflineFirstTransactionRepository repo;

  setUpAll(() {
    registerFallbackValue(
      TransactionEntity(
        id: 'fallback',
        title: 'Fallback',
        type: TransactionType.expense,
        amount: 1,
        currency: CurrencyCode.usd,
        date: DateTime.utc(2026, 1, 1),
      ),
    );
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('offline_sync_test_');
    Hive.init(tempDir.path);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    storage = AccountHiveStorage(
      secureStorage: SecureStorageService(),
      legacyPrefs: prefs,
      keyProvider: (uidHash) async => _testKeyFor(uidHash),
    );

    netController = StreamController<bool>.broadcast();
    connectivity = ConnectivityMonitor(
      overrideStream: netController.stream,
      initialOnline: false,
      debounceDuration: Duration.zero,
    );
    await connectivity.initialize();

    gateway = _MockCloudGateway();
    cloudStream = StreamController<List<TransactionEntity>>.broadcast();
    when(() => gateway.watchTransactionsForUid(any()))
        .thenAnswer((_) => cloudStream.stream);
    when(
      () => gateway.upsertFullTransaction(
        uid: any(named: 'uid'),
        transaction: any(named: 'transaction'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => gateway.deleteTransactionForUid(
        uid: any(named: 'uid'),
        transactionId: any(named: 'transactionId'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => gateway.upsertUserProfileForUid(
        uid: any(named: 'uid'),
        displayName: any(named: 'displayName'),
        email: any(named: 'email'),
        defaultDailyRate: any(named: 'defaultDailyRate'),
        isInitialCreate: any(named: 'isInitialCreate'),
      ),
    ).thenAnswer((_) async {});
    when(() => gateway.fetchUserDailyRate(any())).thenAnswer((_) async => null);
    when(() => gateway.watchUserDailyRate(any()))
        .thenAnswer((_) => const Stream<double?>.empty());
    when(() => gateway.resetSessionState()).thenReturn(null);

    syncEngine = OfflineSyncEngine(
      storage: storage,
      connectivity: connectivity,
      cloudGateway: gateway,
      verifyAuthUid: (uid) => uid == 'uid_1',
      observeLifecycle: false,
    );
    syncEngine.onInit();

    repo = OfflineFirstTransactionRepository(
      storage: storage,
      syncEngine: syncEngine,
      currentUserId: () => 'uid_1',
    );

    await storage.openForUser('uid_1');
    syncEngine.startForUser(
      uid: 'uid_1',
      sessionEpoch: 1,
      isCloudAccount: true,
    );
  });

  tearDown(() async {
    await syncEngine.stopAndDetach();
    syncEngine.onClose();
    connectivity.onClose();
    await netController.close();
    await cloudStream.close();
    await storage.dispose();
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('works completely offline, coalesces mutations, and uploads on Wi-Fi restore', () async {
    expect(syncEngine.status.value, SyncStatus.offline);

    // 1. Create USD income offline
    final income = await repo.createTransaction(
      TransactionEntity(
        id: '',
        title: '',
        type: TransactionType.income,
        amount: 100,
        currency: CurrencyCode.usd,
        category: TransactionCategory.salary,
        date: DateTime.utc(2026, 12, 6),
      ),
    );
    expect(income.id, isNotEmpty);
    expect(syncEngine.pendingCount.value, 1);

    // 2. Add a USD -> SYP conversion offline (previously crashed with Firestore runTransaction!)
    final withConversion = await repo.addIncomeConversion(
      transactionId: income.id,
      conversion: ConversionEntity(
        id: '',
        usdAmount: 50,
        exchangeRate: 15000,
        sypAmount: 750000,
        date: DateTime.utc(2026, 12, 6),
      ),
    );
    expect(withConversion.remainingUSD, 50);
    expect(withConversion.conversions.length, 1);
    // Coalesced into the SAME single pending upsert op!
    expect(syncEngine.pendingCount.value, 1);

    // 3. Create & immediately delete a temporary expense offline -> cancels outbox op completely!
    final tempExpense = await repo.createTransaction(
      TransactionEntity(
        id: '',
        title: 'Mistake Entry',
        type: TransactionType.expense,
        amount: 12,
        currency: CurrencyCode.usd,
        date: DateTime.utc(2026, 12, 6),
      ),
    );
    expect(syncEngine.pendingCount.value, 2);
    await repo.deleteTransaction(tempExpense.id);
    expect(syncEngine.pendingCount.value, 1);

    // 4. Enqueue offline dailyRate change
    await syncEngine.enqueueProfileRateUpdate(uid: 'uid_1', dailyRate: 15800);
    expect(syncEngine.pendingCount.value, 2);

    // Zero network calls happened while offline
    verifyNever(
      () => gateway.upsertFullTransaction(
        uid: any(named: 'uid'),
        transaction: any(named: 'transaction'),
      ),
    );

    // 5. Simulate Wi-Fi restored -> automatic FIFO upload!
    netController.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(syncEngine.pendingCount.value, 0);
    expect(syncEngine.status.value, SyncStatus.synced);

    final capturedTx = verify(
      () => gateway.upsertFullTransaction(
        uid: 'uid_1',
        transaction: captureAny(named: 'transaction'),
      ),
    ).captured;
    expect(capturedTx.length, 1);
    final uploaded = capturedTx.single as TransactionEntity;
    expect(uploaded.id, income.id);
    expect(uploaded.conversions.length, 1);
    expect(uploaded.conversions.first.sypAmount, 750000);

    verifyNever(
      () => gateway.deleteTransactionForUid(
        uid: any(named: 'uid'),
        transactionId: any(named: 'transactionId'),
      ),
    );
    verify(
      () => gateway.upsertUserProfileForUid(
        uid: 'uid_1',
        defaultDailyRate: 15800,
      ),
    ).called(1);
  });

  test('preserves pending local edit when cloud snapshot arrives before push completes', () async {
    // Seed an existing transaction and go online
    final original = TransactionEntity(
      id: 'tx_synced_1',
      title: 'Old Title',
      type: TransactionType.expense,
      amount: 20,
      currency: CurrencyCode.usd,
      date: DateTime.utc(2026, 12, 4),
    );
    await storage.putTransaction('uid_1', original);

    // Go offline and edit it locally
    final edited = await repo.updateTransaction(
      original.copyWith(title: 'Updated Offline Title', amount: 35),
    );
    expect(edited.title, 'Updated Offline Title');
    expect(syncEngine.pendingCount.value, 1);

    // Simulate transient upload failure when Wi-Fi returns so the op stays pending
    when(
      () => gateway.upsertFullTransaction(
        uid: any(named: 'uid'),
        transaction: any(named: 'transaction'),
      ),
    ).thenThrow(const FirestoreDataException('Temporary outage', code: 'unavailable'));

    netController.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(syncEngine.pendingCount.value, 1);

    // Stale cloud snapshot emits the old version + a brand-new doc from another device
    cloudStream.add([
      original,
      TransactionEntity(
        id: 'tx_from_other_device',
        title: 'Phone B Coffee',
        type: TransactionType.expense,
        amount: 5,
        currency: CurrencyCode.usd,
        date: DateTime.utc(2026, 12, 5),
      ),
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Pending local edit MUST be preserved, while other-device doc is merged cleanly!
    final localEdited = storage.readTransactionById('uid_1', 'tx_synced_1');
    final otherDevice = storage.readTransactionById('uid_1', 'tx_from_other_device');
    expect(localEdited?.title, 'Updated Offline Title');
    expect(localEdited?.amount, 35);
    expect(otherDevice?.title, 'Phone B Coffee');

    // Now network recovers -> retry syncNow() uploads the local edit cleanly
    when(
      () => gateway.upsertFullTransaction(
        uid: any(named: 'uid'),
        transaction: any(named: 'transaction'),
      ),
    ).thenAnswer((_) async {});
    await syncEngine.syncNow();
    expect(syncEngine.pendingCount.value, 0);
    expect(syncEngine.status.value, SyncStatus.synced);
  });

  test('sets isInitialCloudLoading true on fresh online login and clears on first snapshot', () async {
    // Detach first so going online doesn't pre-stamp lastSyncedAt before fresh login
    await syncEngine.stopAndDetach();
    netController.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await storage.openForUser('uid_1');

    syncEngine.startForUser(
      uid: 'uid_1',
      sessionEpoch: 10,
      isCloudAccount: true,
    );
    expect(syncEngine.isInitialCloudLoading.value, isTrue);

    // First cloud snapshot arrives -> shimmer clears immediately
    cloudStream.add(const []);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(syncEngine.isInitialCloudLoading.value, isFalse);

    // Subsequent login for same user with warm Hive cache does NOT trigger shimmer
    await syncEngine.stopAndDetach();
    await storage.openForUser('uid_1');
    syncEngine.startForUser(
      uid: 'uid_1',
      sessionEpoch: 11,
      isCloudAccount: true,
    );
    expect(syncEngine.isInitialCloudLoading.value, isFalse);
  });

  test('ConnectivityMonitor.initialize awaits in-flight checkConnectivity started in onInit', () async {
    final mockConnectivity = _MockConnectivity();
    final checkCompleter = Completer<List<ConnectivityResult>>();
    when(mockConnectivity.checkConnectivity)
        .thenAnswer((_) => checkCompleter.future);
    when(() => mockConnectivity.onConnectivityChanged)
        .thenAnswer((_) => const Stream<List<ConnectivityResult>>.empty());

    final monitor = ConnectivityMonitor(
      connectivity: mockConnectivity,
      initialOnline: true,
      debounceDuration: Duration.zero,
    );
    // Simulates Get.put(ConnectivityMonitor()) calling onInit() before await initialize().
    monitor.onInit();

    var initCompleted = false;
    final initFuture = monitor.initialize().then((_) => initCompleted = true);

    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(initCompleted, isFalse);

    // Device launched with Wi-Fi disconnected -> checkConnectivity resolves to none.
    checkCompleter.complete(const [ConnectivityResult.none]);
    await initFuture;

    expect(initCompleted, isTrue);
    expect(monitor.isOnline.value, isFalse);
    monitor.onClose();
  });

  test('preserves cached Hive data on dead Wi-Fi (no internet) and reconciles once internet returns', () async {
    // 1. Seed existing cached transactions from a previous online session
    final cachedIncome = TransactionEntity(
      id: 'tx_cached_income',
      title: '',
      type: TransactionType.income,
      amount: 500,
      currency: CurrencyCode.usd,
      category: TransactionCategory.salary,
      date: DateTime.utc(2026, 12, 1),
    );
    final cachedExpense = TransactionEntity(
      id: 'tx_cached_expense',
      title: 'Groceries',
      type: TransactionType.expense,
      amount: 150000,
      currency: CurrencyCode.syp,
      date: DateTime.utc(2026, 12, 2),
    );
    await storage.putTransaction('uid_1', cachedIncome);
    await storage.putTransaction('uid_1', cachedExpense);
    await storage.saveLastSyncedAt('uid_1', DateTime.utc(2026, 12, 2));
    await syncEngine.stopAndDetach();

    // 2. Cold launch while connected to Wi-Fi that has NO internet:
    //    - Connectivity reports online (Wi-Fi interface is UP)
    //    - Remote profile fetch times out (deadline-exceeded)
    //    - watchTransactionsForUid filters out Firestore isFromCache snapshots,
    //      so cloudStream emits nothing while internet is unavailable.
    when(() => gateway.fetchUserDailyRate(any())).thenThrow(
      const FirestoreDataException(
        'No internet connection. Please try again when online.',
        code: 'deadline-exceeded',
      ),
    );

    netController.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await storage.openForUser('uid_1');

    syncEngine.startForUser(
      uid: 'uid_1',
      sessionEpoch: 20,
      isCloudAccount: true,
    );
    await Future<void>.delayed(const Duration(milliseconds: 60));

    // Cached data MUST stay 100% intact (never wiped to 0) and status must be offline
    final preserved = storage.readTransactions('uid_1');
    expect(preserved.length, 2);
    expect(preserved.map((t) => t.id), containsAll(['tx_cached_income', 'tx_cached_expense']));
    expect(syncEngine.isInitialCloudLoading.value, isFalse);
    expect(syncEngine.status.value, SyncStatus.offline);

    // 3. Internet returns -> real server snapshot arrives and reconciles smoothly
    when(() => gateway.fetchUserDailyRate(any())).thenAnswer((_) async => 15000);
    final serverAdded = TransactionEntity(
      id: 'tx_server_new',
      title: 'Coffee',
      type: TransactionType.expense,
      amount: 3,
      currency: CurrencyCode.usd,
      date: DateTime.utc(2026, 12, 3),
    );
    cloudStream.add([cachedIncome, cachedExpense, serverAdded]);
    await Future<void>.delayed(const Duration(milliseconds: 60));

    final reconciled = storage.readTransactions('uid_1');
    expect(reconciled.length, 3);
    expect(syncEngine.status.value, SyncStatus.synced);
  });
}
