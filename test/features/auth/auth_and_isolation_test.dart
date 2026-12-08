import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations_ar.dart';
import 'package:expense_tracker/core/l10n/app_localizations_en.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/core/session/account_session_coordinator.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/core/sync/cloud_sync_gateway.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/auth/data/firebase_auth_service.dart';
import 'package:expense_tracker/features/auth/domain/entities/app_user.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/auth/presentation/utils/auth_error_mapper.dart';
import 'package:expense_tracker/features/overview/presentation/controllers/overview_controller.dart';
import 'package:expense_tracker/features/settings/data/datasources/local_settings_datasource.dart';
import 'package:expense_tracker/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/data/repositories/offline_first_transaction_repository.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/compute_monthly_summary_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/filter_transactions_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/validate_transaction_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockCloudGateway extends Mock implements CloudSyncGateway {}

Uint8List _testKeyFor(String uidHash) {
  final seed = utf8.encode(uidHash);
  return Uint8List.fromList(
    List<int>.generate(32, (i) => (seed[i % seed.length] + i * 19) & 0xFF),
  );
}

void main() {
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

  group('AppUser', () {
    test('computes initials and firstName from full name', () {
      const user = AppUser(
        uid: 'u1',
        email: 'hasan@example.com',
        displayName: 'Hasan Sawaf',
      );
      expect(user.firstName, 'Hasan');
      expect(user.initials, 'HS');
    });

    test('falls back cleanly to email prefix when displayName is empty', () {
      const user = AppUser(uid: 'u2', email: 'sara@example.com');
      expect(user.effectiveName, 'sara');
      expect(user.firstName, 'sara');
      expect(user.initials, 'S');
    });
  });

  group('AuthErrorMapper', () {
    final en = AppLocalizationsEn();
    final ar = AppLocalizationsAr();

    test('maps backend error codes and raw messages accurately', () {
      expect(
        AuthErrorMapper.fromCode('invalid-credential'),
        AuthErrorCode.wrongCredentials,
      );
      expect(
        AuthErrorMapper.fromCode('email-already-in-use'),
        AuthErrorCode.emailAlreadyInUse,
      );
      expect(
        AuthErrorMapper.fromCode(
          'unknown',
          rawMessage:
              'An internal error has occurred. [ CONFIGURATION_NOT_FOUND ]',
        ),
        AuthErrorCode.serviceUnavailable,
      );
      expect(
        AuthErrorMapper.fromCode('network-request-failed'),
        AuthErrorCode.networkError,
      );
    });

    test('never leaks the word Firebase in any localized error message', () {
      for (final code in AuthErrorCode.values) {
        final enMsg = AuthErrorMapper.localize(code, en);
        final arMsg = AuthErrorMapper.localize(code, ar);

        expect(enMsg.trim().isNotEmpty, isTrue);
        expect(arMsg.trim().isNotEmpty, isTrue);
        expect(enMsg.toLowerCase().contains('firebase'), isFalse);
        expect(arMsg.toLowerCase().contains('firebase'), isFalse);
      }
    });
  });

  group('Multi-Account Isolation, Offline Queue & Zero-Leak Session Teardown', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('multi_account_iso_');
      Hive.init(tempDir.path);
    });

    tearDown(() async {
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('isolates transactions, outbox, settings, and form drafts across User A <-> User B', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final secure = SecureStorageService();

      var currentUid = '';
      final netStream = StreamController<bool>.broadcast();
      final connectivity = ConnectivityMonitor(
        overrideStream: netStream.stream,
        initialOnline: false,
        debounceDuration: Duration.zero,
      );
      await connectivity.initialize();

      final storage = AccountHiveStorage(
        secureStorage: secure,
        legacyPrefs: prefs,
        keyProvider: (uidHash) async => _testKeyFor(uidHash),
      );

      final gateway = _MockCloudGateway();
      final uploadedByUid = <String, List<String>>{};
      when(() => gateway.watchTransactionsForUid(any()))
          .thenAnswer((_) => const Stream<List<TransactionEntity>>.empty());
      when(
        () => gateway.upsertFullTransaction(
          uid: any(named: 'uid'),
          transaction: any(named: 'transaction'),
        ),
      ).thenAnswer((inv) async {
        final uid = inv.namedArguments[#uid] as String;
        final tx = inv.namedArguments[#transaction] as TransactionEntity;
        uploadedByUid.putIfAbsent(uid, () => []).add(tx.id);
      });
      when(
        () => gateway.upsertUserProfileForUid(
          uid: any(named: 'uid'),
          displayName: any(named: 'displayName'),
          email: any(named: 'email'),
          defaultDailyRate: any(named: 'defaultDailyRate'),
          isInitialCreate: any(named: 'isInitialCreate'),
        ),
      ).thenAnswer((_) async {});
      when(() => gateway.fetchUserDailyRate(any()))
          .thenAnswer((_) async => null);
      when(() => gateway.watchUserDailyRate(any()))
          .thenAnswer((_) => const Stream<double?>.empty());
      when(() => gateway.resetSessionState()).thenReturn(null);

      final syncEngine = OfflineSyncEngine(
        storage: storage,
        connectivity: connectivity,
        cloudGateway: gateway,
        verifyAuthUid: (uid) => currentUid == uid,
        observeLifecycle: false,
      )..onInit();

      final coordinator = AccountSessionCoordinator(
        storage: storage,
        syncEngine: syncEngine,
      );

      final authService = FirebaseAuthService(
        secureStorage: secure,
        prefs: prefs,
      );
      final authCtrl = AuthController(
        authService: authService,
        prefs: prefs,
        sessionCoordinator: coordinator,
      )..onInit();

      final settingsRepo = SettingsRepositoryImpl(
        LocalSettingsDataSource(prefs, accountStorage: storage),
      );
      final settingsCtrl = AppSettingsController(
        repository: settingsRepo,
        connectivityMonitor: connectivity,
        syncEngine: syncEngine,
      )..onInit();

      final txRepo = OfflineFirstTransactionRepository(
        storage: storage,
        syncEngine: syncEngine,
        currentUserId: () => currentUid,
      );
      const validator = ValidateTransactionUseCase();
      final createTx = CreateTransactionUseCase(txRepo, validator);
      final updateTx = UpdateTransactionUseCase(txRepo, validator);
      final deleteTx = DeleteTransactionUseCase(txRepo);
      final deleteConv = DeleteIncomeConversionUseCase(txRepo);

      final overviewCtrl = OverviewController(
        watchTransactions: WatchTransactionsUseCase(txRepo),
        watchTransactionsInRange: WatchTransactionsInRangeUseCase(txRepo),
        computeMonthlySummary: const ComputeMonthlySummaryUseCase(),
        authController: authCtrl,
        settingsController: settingsCtrl,
      )..onInit();

      final txCtrl = TransactionsController(
        watchTransactions: WatchTransactionsUseCase(txRepo),
        filterTransactions: const FilterTransactionsUseCase(),
        deleteTransaction: deleteTx,
        deleteIncomeConversion: deleteConv,
        authController: authCtrl,
        settingsController: settingsCtrl,
      )..onInit();

      final formCtrl = TransactionFormController(
        createTransaction: createTx,
        updateTransaction: updateTx,
        settingsController: settingsCtrl,
      );

      coordinator
        ..registerParticipant(
          onAttach: (uid, _) => settingsCtrl.loadAccountScopedSettings(uid),
          onReset: settingsCtrl.resetAccountScopedSettings,
        )
        ..registerParticipant(
          onAttach: overviewCtrl.attachForUser,
          onReset: overviewCtrl.resetForAccountChange,
        )
        ..registerParticipant(
          onAttach: txCtrl.attachForUser,
          onReset: txCtrl.resetForAccountChange,
        )
        ..registerParticipant(
          onReset: formCtrl.resetForAccountChange,
        );

      const userA = AppUser(
        uid: 'user_a',
        email: 'a@example.com',
        displayName: 'Alice',
        isCloudAccount: true,
      );
      const userB = AppUser(
        uid: 'user_b',
        email: 'b@example.com',
        displayName: 'Bob',
        isCloudAccount: true,
      );

      // --- 1. User A signs in OFFLINE ---
      currentUid = userA.uid;
      authCtrl.user.value = userA;
      await coordinator.activateSession(userA);

      // Device-level theme/locale + account-level rate/currency
      await settingsCtrl.setLocale(const Locale('ar'));
      await settingsCtrl.setDailyRate(16200);
      await settingsCtrl.setBalanceCurrency(CurrencyCode.syp);

      // User A creates an offline expense + leaves an unsaved form draft + search filter
      final txA = await createTx(
        TransactionEntity(
          id: '',
          title: 'Alice Private Groceries',
          type: TransactionType.expense,
          amount: 45,
          currency: CurrencyCode.usd,
          date: DateTime.now().toUtc(),
        ),
      );
      formCtrl.title.value = 'Alice Secret Draft';
      formCtrl.amount.value = 999;
      formCtrl.notes.value = 'Do not show to Bob';
      txCtrl.setSearchQuery('Alice');

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(txCtrl.allTransactions.length, 1);
      expect(syncEngine.pendingCount.value, 2); // txA + dailyRate

      // --- 2. User A signs out -> ZERO state remains in RAM or open Hive boxes ---
      await coordinator.teardownSession();
      currentUid = '';
      authCtrl.user.value = null;

      expect(txCtrl.allTransactions, isEmpty);
      expect(txCtrl.filteredTransactions, isEmpty);
      expect(txCtrl.searchText.value, isEmpty);
      expect(overviewCtrl.summary.value, isNull);
      expect(formCtrl.title.value, isEmpty);
      expect(formCtrl.amount.value, 0);
      expect(formCtrl.notes.value, isEmpty);
      expect(settingsCtrl.dailyRate, AppConstants.defaultExchangeRate);
      expect(settingsCtrl.balanceCurrency, CurrencyCode.usd);
      expect(settingsCtrl.isArabic, isTrue); // Device locale stays intact
      expect(Hive.isBoxOpen(AccountHiveStorage.txBoxName('user_a')), isFalse);
      expect(syncEngine.pendingCount.value, 0);

      // --- 3. Wi-Fi returns & User B signs in ---
      netStream.add(true);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      currentUid = userB.uid;
      authCtrl.user.value = userB;
      await coordinator.activateSession(userB);
      await Future<void>.delayed(const Duration(milliseconds: 60));

      // User B sees ZERO data from User A and User A's outbox NEVER uploads under User B!
      expect(txCtrl.allTransactions, isEmpty);
      expect(settingsCtrl.dailyRate, AppConstants.defaultExchangeRate);
      expect(settingsCtrl.balanceCurrency, CurrencyCode.usd);
      expect(uploadedByUid['user_a'], isNull);
      expect(uploadedByUid['user_b'], isNull);

      // User B creates their own transaction -> uploads strictly under user_b
      final txB = await createTx(
        TransactionEntity(
          id: '',
          title: '',
          type: TransactionType.income,
          amount: 1200,
          currency: CurrencyCode.usd,
          category: TransactionCategory.salary,
          date: DateTime.now().toUtc(),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(txCtrl.allTransactions.length, 1);
      expect(txCtrl.allTransactions.first.id, txB.id);
      expect(uploadedByUid['user_b'], [txB.id]);
      expect(uploadedByUid['user_a'], isNull);

      // --- 4. User B signs out & User A signs back in ONLINE ---
      await coordinator.teardownSession();
      currentUid = userA.uid;
      authCtrl.user.value = userA;
      await coordinator.activateSession(userA);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      // User A's isolated preferences & offline entry restore AND automatically upload under user_a!
      expect(settingsCtrl.dailyRate, 16200);
      expect(settingsCtrl.balanceCurrency, CurrencyCode.syp);
      expect(txCtrl.allTransactions.length, 1);
      expect(txCtrl.allTransactions.first.id, txA.id);
      expect(uploadedByUid['user_a'], [txA.id]);
      expect(syncEngine.pendingCount.value, 0);
      expect(syncEngine.status.value, SyncStatus.synced);

      // Cleanup
      await coordinator.teardownSession();
      overviewCtrl.onClose();
      txCtrl.onClose();
      authCtrl.onClose();
      syncEngine.onClose();
      connectivity.onClose();
      await netStream.close();
      await storage.dispose();
    });
  });
}
