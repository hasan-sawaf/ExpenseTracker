import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/core/session/account_session_coordinator.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/auth/data/firebase_auth_service.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/navigation/presentation/controllers/app_refresh_controller.dart';
import 'package:expense_tracker/features/overview/presentation/controllers/overview_controller.dart';
import 'package:expense_tracker/features/settings/data/datasources/lirascope_api_datasource.dart';
import 'package:expense_tracker/features/settings/data/datasources/local_settings_datasource.dart';
import 'package:expense_tracker/features/settings/data/repositories/live_exchange_rate_repository_impl.dart';
import 'package:expense_tracker/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:expense_tracker/features/settings/domain/repositories/live_exchange_rate_repository.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/settings/domain/usecases/fetch_live_exchange_rate_usecase.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/data/datasources/firestore_transaction_datasource.dart';
import 'package:expense_tracker/features/transactions/data/repositories/offline_first_transaction_repository.dart';
import 'package:expense_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/compute_monthly_summary_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/filter_transactions_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/validate_transaction_usecase.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Registers all Clean Architecture layers, encrypted per-account Hive storage,
/// offline sync engine, session coordinator, MVVM GetX Controllers, and GoRouter.
Future<void> initAppDependencies({
  required bool useCloudBackend,
  SecureStorageService? secureStorage,
}) async {
  // 1. External, Security & Connectivity Services
  final prefs = await SharedPreferences.getInstance();
  Get.put<SharedPreferences>(prefs, permanent: true);

  final secure = secureStorage ?? SecureStorageService();
  Get.put<SecureStorageService>(secure, permanent: true);

  final connectivityMonitor = Get.put<ConnectivityMonitor>(
    ConnectivityMonitor(),
    permanent: true,
  );
  await connectivityMonitor.initialize();

  late FirebaseAuthService authService;
  String resolveUid() => authService.currentUser?.uid ?? '';

  FirestoreTransactionDataSource? firestoreDataSource;
  if (useCloudBackend) {
    firestoreDataSource = FirestoreTransactionDataSource(
      currentUserId: resolveUid,
    );
    Get.put<FirestoreTransactionDataSource>(
      firestoreDataSource,
      permanent: true,
    );
  }

  authService = FirebaseAuthService(
    secureStorage: secure,
    prefs: prefs,
    firestoreDataSource: firestoreDataSource,
  );
  Get.put<FirebaseAuthService>(authService, permanent: true);

  // 2. Per-Account Encrypted Hive Storage + Optional Cloud Sync Gateway
  final hiveStorage = AccountHiveStorage(
    secureStorage: secure,
    legacyPrefs: prefs,
  );
  Get.put<AccountHiveStorage>(hiveStorage, permanent: true);

  // Late-bound reference so OfflineSyncEngine can hydrate remote dailyRate into
  // AppSettingsController without circular construction.
  AppSettingsController? settingsCtrlRef;

  final syncEngine = Get.put<OfflineSyncEngine>(
    OfflineSyncEngine(
      storage: hiveStorage,
      connectivity: connectivityMonitor,
      cloudGateway: firestoreDataSource,
      verifyAuthUid: (uid) => authService.currentUser?.uid == uid,
      onRemoteDailyRateFetched: (uid, rate) async {
        await settingsCtrlRef?.applyRemoteDailyRate(uid, rate);
      },
    ),
    permanent: true,
  );

  final sessionCoordinator = Get.put<AccountSessionCoordinator>(
    AccountSessionCoordinator(
      storage: hiveStorage,
      syncEngine: syncEngine,
    ),
    permanent: true,
  );

  // 3. Data Sources & Offline-First Repositories
  Get.put<LocalSettingsDataSource>(
    LocalSettingsDataSource(prefs, accountStorage: hiveStorage),
    permanent: true,
  );

  Get.put<SettingsRepository>(
    SettingsRepositoryImpl(Get.find<LocalSettingsDataSource>()),
    permanent: true,
  );

  final liraScopeDataSource = Get.put<LiraScopeApiDataSource>(
    LiraScopeApiDataSource(),
    permanent: true,
  );

  final liveRateRepo = Get.put<LiveExchangeRateRepository>(
    LiveExchangeRateRepositoryImpl(liraScopeDataSource),
    permanent: true,
  );

  final fetchLiveRateUseCase = Get.put<FetchLiveExchangeRateUseCase>(
    FetchLiveExchangeRateUseCase(liveRateRepo),
    permanent: true,
  );

  Get.put<TransactionRepository>(
    OfflineFirstTransactionRepository(
      storage: hiveStorage,
      syncEngine: syncEngine,
      currentUserId: resolveUid,
    ),
    permanent: true,
  );

  // 4. Pure Domain UseCases
  const validator = ValidateTransactionUseCase();
  const computeSummary = ComputeMonthlySummaryUseCase();
  const filterUseCase = FilterTransactionsUseCase();

  Get.put<ValidateTransactionUseCase>(validator, permanent: true);
  Get.put<ComputeMonthlySummaryUseCase>(computeSummary, permanent: true);
  Get.put<FilterTransactionsUseCase>(filterUseCase, permanent: true);

  double resolveDailyRate() =>
      settingsCtrlRef?.dailyRate ?? AppConstants.defaultExchangeRate;

  final txRepo = Get.find<TransactionRepository>();
  Get.put(WatchTransactionsUseCase(txRepo), permanent: true);
  Get.put(WatchTransactionsInRangeUseCase(txRepo), permanent: true);
  Get.put(
    CreateTransactionUseCase(
      txRepo,
      validator,
      currentRate: resolveDailyRate,
    ),
    permanent: true,
  );
  Get.put(
    UpdateTransactionUseCase(
      txRepo,
      validator,
      currentRate: resolveDailyRate,
    ),
    permanent: true,
  );
  Get.put(
    DeleteTransactionUseCase(
      txRepo,
      validator: validator,
      currentRate: resolveDailyRate,
    ),
    permanent: true,
  );
  Get.put(AddIncomeConversionUseCase(txRepo, validator), permanent: true);
  Get.put(DeleteIncomeConversionUseCase(txRepo), permanent: true);

  // 5. GetX Controllers (MVVM ViewModels)
  final authController = Get.put(
    AuthController(
      authService: authService,
      prefs: prefs,
      sessionCoordinator: sessionCoordinator,
      firestoreDataSource: firestoreDataSource,
    ),
    permanent: true,
  );

  final settingsController = Get.put(
    AppSettingsController(
      repository: Get.find<SettingsRepository>(),
      connectivityMonitor: connectivityMonitor,
      syncEngine: syncEngine,
      fetchLiveExchangeRate: fetchLiveRateUseCase,
    ),
    permanent: true,
  );
  settingsCtrlRef = settingsController;

  final overviewController = Get.put(
    OverviewController(
      watchTransactions: Get.find<WatchTransactionsUseCase>(),
      watchTransactionsInRange: Get.find<WatchTransactionsInRangeUseCase>(),
      computeMonthlySummary: computeSummary,
      authController: authController,
      settingsController: settingsController,
    ),
    permanent: true,
  );

  final transactionsController = Get.put(
    TransactionsController(
      watchTransactions: Get.find<WatchTransactionsUseCase>(),
      filterTransactions: filterUseCase,
      deleteTransaction: Get.find<DeleteTransactionUseCase>(),
      deleteIncomeConversion: Get.find<DeleteIncomeConversionUseCase>(),
      authController: authController,
      settingsController: settingsController,
    ),
    permanent: true,
  );

  final formController = Get.put(
    TransactionFormController(
      createTransaction: Get.find<CreateTransactionUseCase>(),
      updateTransaction: Get.find<UpdateTransactionUseCase>(),
      settingsController: settingsController,
      transactionsController: transactionsController,
      validator: validator,
    ),
    permanent: true,
  );

  final refreshController = Get.put(
    AppRefreshController(
      settingsController: settingsController,
      syncEngine: syncEngine,
      overviewController: overviewController,
      transactionsController: transactionsController,
    ),
    permanent: true,
  );

  // Register strict deterministic attach & teardown order on AccountSessionCoordinator.
  sessionCoordinator
    ..registerParticipant(
      onAttach: (uid, _) => settingsController.loadAccountScopedSettings(uid),
      onReset: settingsController.resetAccountScopedSettings,
    )
    ..registerParticipant(
      onAttach: overviewController.attachForUser,
      onReset: overviewController.resetForAccountChange,
    )
    ..registerParticipant(
      onAttach: transactionsController.attachForUser,
      onReset: transactionsController.resetForAccountChange,
    )
    ..registerParticipant(
      onAttach: (_, _) => formController.resetForAccountChange(),
      onReset: formController.resetForAccountChange,
    )
    ..registerParticipant(
      onReset: refreshController.resetForAccountChange,
    );

  // If a returning user already has a persisted auth session (online OR offline),
  // open their isolated encrypted Hive boxes BEFORE rendering the first frame.
  final existingUser = authService.currentUser;
  if (existingUser != null) {
    await sessionCoordinator.activateSession(existingUser);
  }

  // 6. Declarative Router guarded by onboarding & authentication state
  Get.put<GoRouter>(
    createAppRouter(authController),
    permanent: true,
  );
}
