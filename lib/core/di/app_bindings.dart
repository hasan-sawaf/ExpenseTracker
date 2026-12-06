import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/auth/data/firebase_auth_service.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/overview/presentation/controllers/overview_controller.dart';
import 'package:expense_tracker/features/settings/data/datasources/local_settings_datasource.dart';
import 'package:expense_tracker/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/data/datasources/dataconnect_transaction_datasource.dart';
import 'package:expense_tracker/features/transactions/data/datasources/in_memory_transaction_datasource.dart';
import 'package:expense_tracker/features/transactions/data/datasources/transaction_remote_datasource.dart';
import 'package:expense_tracker/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:expense_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/compute_monthly_summary_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/filter_transactions_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/validate_transaction_usecase.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Registers all Clean Architecture layers & MVVM GetX Controllers via GetX DI.
Future<void> initAppDependencies({
  required bool useFirebaseDataConnect,
  SecureStorageService? secureStorage,
}) async {
  // 1. External & Security Services
  final prefs = await SharedPreferences.getInstance();
  Get.put<SharedPreferences>(prefs, permanent: true);

  final secure = secureStorage ?? SecureStorageService();
  Get.put<SecureStorageService>(secure, permanent: true);

  final authService = FirebaseAuthService(secureStorage: secure);
  Get.put<FirebaseAuthService>(authService, permanent: true);

  // 2. Data Sources
  Get.put<LocalSettingsDataSource>(
    LocalSettingsDataSource(prefs),
    permanent: true,
  );

  DataConnectTransactionDataSource? dcDataSource;
  final TransactionRemoteDataSource remoteDataSource;
  if (useFirebaseDataConnect) {
    dcDataSource = DataConnectTransactionDataSource();
    remoteDataSource = dcDataSource;
  } else {
    remoteDataSource = InMemoryTransactionDataSource();
  }
  Get.put<TransactionRemoteDataSource>(remoteDataSource, permanent: true);

  // 3. Repositories
  Get.put<SettingsRepository>(
    SettingsRepositoryImpl(Get.find<LocalSettingsDataSource>()),
    permanent: true,
  );
  Get.put<TransactionRepository>(
    TransactionRepositoryImpl(Get.find<TransactionRemoteDataSource>()),
    permanent: true,
  );

  // 4. Pure Domain UseCases
  const validator = ValidateTransactionUseCase();
  const computeSummary = ComputeMonthlySummaryUseCase();
  const filterUseCase = FilterTransactionsUseCase();

  Get.put<ValidateTransactionUseCase>(validator, permanent: true);
  Get.put<ComputeMonthlySummaryUseCase>(computeSummary, permanent: true);
  Get.put<FilterTransactionsUseCase>(filterUseCase, permanent: true);

  final txRepo = Get.find<TransactionRepository>();
  Get.put(WatchTransactionsUseCase(txRepo), permanent: true);
  Get.put(WatchTransactionsInRangeUseCase(txRepo), permanent: true);
  Get.put(CreateTransactionUseCase(txRepo, validator), permanent: true);
  Get.put(UpdateTransactionUseCase(txRepo, validator), permanent: true);
  Get.put(DeleteTransactionUseCase(txRepo), permanent: true);
  Get.put(AddIncomeConversionUseCase(txRepo, validator), permanent: true);
  Get.put(DeleteIncomeConversionUseCase(txRepo), permanent: true);

  // 5. GetX Controllers (MVVM ViewModels)
  final authController = Get.put(
    AuthController(authService: authService),
    permanent: true,
  );

  final settingsController = Get.put(
    AppSettingsController(
      repository: Get.find<SettingsRepository>(),
      dataConnectDataSource: dcDataSource,
    ),
    permanent: true,
  );

  Get.put(
    OverviewController(
      watchTransactionsInRange: Get.find<WatchTransactionsInRangeUseCase>(),
      computeMonthlySummary: computeSummary,
      authController: authController,
    ),
    permanent: true,
  );

  Get.put(
    TransactionsController(
      watchTransactions: Get.find<WatchTransactionsUseCase>(),
      filterTransactions: filterUseCase,
      deleteTransaction: Get.find<DeleteTransactionUseCase>(),
      deleteIncomeConversion: Get.find<DeleteIncomeConversionUseCase>(),
      authController: authController,
    ),
    permanent: true,
  );

  Get.put(
    TransactionFormController(
      createTransaction: Get.find<CreateTransactionUseCase>(),
      updateTransaction: Get.find<UpdateTransactionUseCase>(),
      settingsController: settingsController,
    ),
    permanent: true,
  );
}
