import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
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

      // User A records income first ($200), then creates an offline expense ($45)
      // + leaves an unsaved form draft + search filter. Attempting an expense > $155
      // remaining must be rejected so balance never goes negative.
      final incA = await createTx(
        TransactionEntity(
          id: '',
          title: '',
          type: TransactionType.income,
          amount: 200,
          currency: CurrencyCode.usd,
          category: TransactionCategory.salary,
          date: DateTime.now().toUtc(),
        ),
      );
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
      await expectLater(
        () => createTx(
          TransactionEntity(
            id: '',
            title: 'Too Expensive',
            type: TransactionType.expense,
            amount: 160,
            currency: CurrencyCode.usd,
            date: DateTime.now().toUtc(),
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
      formCtrl.title.value = 'Alice Secret Draft';
      formCtrl.amount.value = 999;
      formCtrl.notes.value = 'Do not show to Bob';
      txCtrl.setSearchQuery('Alice');

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(txCtrl.allTransactions.length, 2);
      expect(syncEngine.pendingCount.value, 3); // incA + txA + dailyRate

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
      expect(txCtrl.allTransactions.length, 2);
      expect(txCtrl.allTransactions.map((t) => t.id), containsAll([incA.id, txA.id]));
      expect(uploadedByUid['user_a'], containsAll([incA.id, txA.id]));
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

    test('enforces strict Google vs Email provider isolation and permanent account deletion lockout', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final secure = SecureStorageService();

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
      final syncEngine = OfflineSyncEngine(
        storage: storage,
        connectivity: connectivity,
        observeLifecycle: false,
      )..onInit();
      final coordinator = AccountSessionCoordinator(
        storage: storage,
        syncEngine: syncEngine,
      );

      ({String email, String displayName})? nextGooglePick;
      final authService = FirebaseAuthService(
        secureStorage: secure,
        prefs: prefs,
        testGoogleAccountPicker: () async => nextGooglePick,
      );
      final authCtrl = AuthController(
        authService: authService,
        prefs: prefs,
        sessionCoordinator: coordinator,
      )..onInit();

      // 1. Register an Email/Password user -> must block Google sign-in for that same email.
      final createdEmail = await authCtrl.register(
        fullName: 'Sara Email',
        email: 'sara@gmail.com',
        password: 'password123',
      );
      expect(createdEmail, isTrue);
      expect(authCtrl.user.value?.isEmailSignIn, isTrue);
      expect(authCtrl.user.value?.isGoogleSignIn, isFalse);

      await authCtrl.signOut();

      nextGooglePick = (email: 'sara@gmail.com', displayName: 'Sara G');
      final googleAttemptOnEmailUser = await authCtrl.signInWithGoogle();
      expect(googleAttemptOnEmailUser, isFalse);
      expect(authCtrl.errorCode.value, AuthErrorCode.useEmailSignInInstead);
      expect(authCtrl.isAuthenticated, isFalse);

      // 2. Sign in with a Google user -> must block Email Sign-In, Register & Reset Password.
      nextGooglePick = (email: 'omar.google@gmail.com', displayName: 'Omar Google');
      final googleLoginOk = await authCtrl.signInWithGoogle();
      expect(googleLoginOk, isTrue);
      expect(authCtrl.user.value?.isGoogleSignIn, isTrue);
      expect(authCtrl.isGoogleUser, isTrue);

      final googleUid = authCtrl.uid!;
      await storage.putTransaction(
        googleUid,
        TransactionEntity(
          id: 'g_tx_1',
          title: '',
          type: TransactionType.income,
          amount: 500,
          currency: CurrencyCode.usd,
          category: TransactionCategory.salary,
          date: DateTime.utc(2026, 12, 8),
        ),
      );
      expect(storage.readTransactions(googleUid).length, 1);

      await authCtrl.signOut();

      final emailLoginOnGoogleUser = await authCtrl.signIn(
        email: 'omar.google@gmail.com',
        password: 'anypassword',
      );
      expect(emailLoginOnGoogleUser, isFalse);
      expect(authCtrl.errorCode.value, AuthErrorCode.useGoogleSignInInstead);

      final emailRegisterOnGoogleUser = await authCtrl.register(
        fullName: 'Omar Two',
        email: 'omar.google@gmail.com',
        password: 'password123',
      );
      expect(emailRegisterOnGoogleUser, isFalse);
      expect(authCtrl.errorCode.value, AuthErrorCode.useGoogleSignInInstead);

      final resetOnGoogleUser =
          await authCtrl.sendPasswordReset('omar.google@gmail.com');
      expect(resetOnGoogleUser, isFalse);
      expect(authCtrl.errorCode.value, AuthErrorCode.useGoogleSignInInstead);

      // 3. Delete Google user's account -> wipes Hive vault AND blocks both Google & Email forever.
      nextGooglePick = (email: 'omar.google@gmail.com', displayName: 'Omar Google');
      expect(await authCtrl.signInWithGoogle(), isTrue);
      expect(await authCtrl.deleteAccount(isOnline: true), isTrue);
      expect(authCtrl.isAuthenticated, isFalse);
      expect(Hive.isBoxOpen(AccountHiveStorage.txBoxName(googleUid)), isFalse);

      await storage.openForUser(googleUid);
      expect(storage.readTransactions(googleUid), isEmpty);
      await storage.closeActiveScope();

      // Cannot re-sign in with Google after deletion
      expect(await authCtrl.signInWithGoogle(), isFalse);
      expect(authCtrl.errorCode.value, AuthErrorCode.accountDeleted);

      // Cannot re-register or sign in or reset password with Email after deletion
      expect(
        await authCtrl.register(
          fullName: 'Omar Reborn',
          email: 'omar.google@gmail.com',
          password: 'password123',
        ),
        isFalse,
      );
      expect(authCtrl.errorCode.value, AuthErrorCode.accountDeleted);
      expect(
        await authCtrl.signIn(
          email: 'omar.google@gmail.com',
          password: 'password123',
        ),
        isFalse,
      );
      expect(authCtrl.errorCode.value, AuthErrorCode.accountDeleted);

      // 4. Delete Email user's account -> blocks both Email and Google forever.
      expect(
        await authCtrl.signIn(
          email: 'sara@gmail.com',
          password: 'password123',
        ),
        isTrue,
      );
      expect(await authCtrl.deleteAccount(isOnline: true), isTrue);

      expect(
        await authCtrl.signIn(
          email: 'sara@gmail.com',
          password: 'password123',
        ),
        isFalse,
      );
      expect(authCtrl.errorCode.value, AuthErrorCode.accountDeleted);
      nextGooglePick = (email: 'sara@gmail.com', displayName: 'Sara G');
      expect(await authCtrl.signInWithGoogle(), isFalse);
      expect(authCtrl.errorCode.value, AuthErrorCode.accountDeleted);

      authCtrl.onClose();
      syncEngine.onClose();
      connectivity.onClose();
      await netStream.close();
      await storage.dispose();
    });
  });

  group('Default SYP Expense, Full Cache Wipe on Sign Out & Empty Fields', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('signout_wipe_');
      Hive.init(tempDir.path);
    });

    tearDown(() async {
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'defaults expense currency to SYP, wipes all local user cache on signOut, and keeps all fields empty on next login',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final secure = SecureStorageService();
        final connectivity = ConnectivityMonitor(
          overrideStream: const Stream<bool>.empty(),
          initialOnline: false,
          debounceDuration: Duration.zero,
        );
        await connectivity.initialize();

        final storage = AccountHiveStorage(
          secureStorage: secure,
          legacyPrefs: prefs,
          keyProvider: (uidHash) async => _testKeyFor(uidHash),
        );
        final syncEngine = OfflineSyncEngine(
          storage: storage,
          connectivity: connectivity,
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
          currentUserId: () => authCtrl.uid ?? '',
        );
        const validator = ValidateTransactionUseCase();
        double rate() => settingsCtrl.dailyRate;

        final txCtrl = TransactionsController(
          watchTransactions: WatchTransactionsUseCase(txRepo),
          filterTransactions: const FilterTransactionsUseCase(),
          deleteTransaction: DeleteTransactionUseCase(
            txRepo,
            validator: validator,
            currentRate: rate,
          ),
          deleteIncomeConversion: DeleteIncomeConversionUseCase(txRepo),
          authController: authCtrl,
          settingsController: settingsCtrl,
        )..onInit();
        final formCtrl = TransactionFormController(
          createTransaction: CreateTransactionUseCase(
            txRepo,
            validator,
            currentRate: rate,
          ),
          updateTransaction: UpdateTransactionUseCase(
            txRepo,
            validator,
            currentRate: rate,
          ),
          settingsController: settingsCtrl,
          transactionsController: txCtrl,
        );

        coordinator
          ..registerParticipant(
            onAttach: (uid, _) => settingsCtrl.loadAccountScopedSettings(uid),
            onReset: settingsCtrl.resetAccountScopedSettings,
          )
          ..registerParticipant(
            onAttach: txCtrl.attachForUser,
            onReset: txCtrl.resetForAccountChange,
          )
          ..registerParticipant(
            onAttach: (_, _) => formCtrl.resetForAccountChange(),
            onReset: formCtrl.resetForAccountChange,
          );

        // 1. User A logs in -> default expense currency is SYP.
        expect(
          await authCtrl.register(
            fullName: 'User A',
            email: 'usera@example.com',
            password: 'password123',
          ),
          isTrue,
        );
        final uidA = authCtrl.uid!;
        expect(formCtrl.type.value, TransactionType.expense);
        expect(formCtrl.currency.value, CurrencyCode.syp);

        // Switching to Income -> USD, then switching back to Expense -> defaults back to SYP.
        formCtrl.setType(TransactionType.income);
        formCtrl.setCurrency(CurrencyCode.usd);
        formCtrl.prepareQuickAdd(TransactionType.expense);
        expect(formCtrl.currency.value, CurrencyCode.syp);

        // Create income & expense so Hive boxes + prefs exist on disk for User A.
        formCtrl.setType(TransactionType.income);
        formCtrl.setCurrency(CurrencyCode.usd);
        formCtrl.amount.value = 100;
        expect(await formCtrl.submit(), isTrue);

        // Type draft values into text fields and search field for User A.
        formCtrl.prepareQuickAdd(TransactionType.expense);
        formCtrl.title.value = 'User A Secret Expense';
        formCtrl.amount.value = 25000;
        formCtrl.notes.value = 'Private Note A';
        txCtrl.setSearchQuery('Secret Query A');

        expect(await Hive.boxExists(AccountHiveStorage.txBoxName(uidA)), isTrue);
        expect(
          await Hive.boxExists(AccountHiveStorage.prefsBoxName(uidA)),
          isTrue,
        );

        // 2. Sign out -> ALL local cached Hive boxes & user data for User A are deleted.
        await authCtrl.signOut();
        expect(authCtrl.isAuthenticated, isFalse);
        expect(
          await Hive.boxExists(AccountHiveStorage.txBoxName(uidA)),
          isFalse,
        );
        expect(
          await Hive.boxExists(AccountHiveStorage.outboxBoxName(uidA)),
          isFalse,
        );
        expect(
          await Hive.boxExists(AccountHiveStorage.prefsBoxName(uidA)),
          isFalse,
        );
        expect(prefs.getString(AppConstants.prefLocalCurrentUserKey), isNull);
        expect(
          prefs.getString('${AppConstants.prefLocalTransactionsPrefix}$uidA'),
          isNull,
        );

        // 3. Sign in with User B -> all text fields are completely empty.
        expect(
          await authCtrl.register(
            fullName: 'User B',
            email: 'userb@example.com',
            password: 'password123',
          ),
          isTrue,
        );
        expect(formCtrl.title.value, isEmpty);
        expect(formCtrl.amount.value, 0.0);
        expect(formCtrl.notes.value, isEmpty);
        expect(formCtrl.type.value, TransactionType.expense);
        expect(formCtrl.currency.value, CurrencyCode.syp);
        expect(txCtrl.searchText.value, isEmpty);
        expect(txCtrl.filter.value.search, isEmpty);

        formCtrl.onClose();
        txCtrl.onClose();
        authCtrl.onClose();
        syncEngine.onClose();
        connectivity.onClose();
        await storage.dispose();
      },
    );
  });
}
