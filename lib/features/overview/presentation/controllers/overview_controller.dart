import 'dart:async';

import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/compute_monthly_summary_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';

/// GetX ViewModel for Overview & Flow Charts.
/// Subscribes to the signed-in user's 6-month reactive stream and clears
/// state immediately upon sign-out so data never leaks across accounts.
class OverviewController extends GetxController {
  OverviewController({
    required this.watchTransactionsInRange,
    required this.computeMonthlySummary,
    required this.authController,
  });

  final WatchTransactionsInRangeUseCase watchTransactionsInRange;
  final ComputeMonthlySummaryUseCase computeMonthlySummary;
  final AuthController authController;

  final RxInt year = DateTime.now().toUtc().year.obs;
  final RxInt month = DateTime.now().toUtc().month.obs;
  final Rx<CashFlowMode> flowMode = CashFlowMode.daily.obs;
  final Rx<TransactionType> breakdownType = TransactionType.expense.obs;

  final RxBool isLoading = false.obs;
  final Rxn<MonthlySummaryEntity> summary = Rxn<MonthlySummaryEntity>();
  final RxnString errorMessage = RxnString();

  StreamSubscription<List<TransactionEntity>>? _streamSub;
  Worker? _authWorker;

  @override
  void onInit() {
    super.onInit();
    _subscribeForSelectedMonth();
    _authWorker = ever(authController.user, (_) => _subscribeForSelectedMonth());
  }

  void selectMonth(int nextYear, int nextMonth) {
    if (nextYear < 1970 || nextYear > 9999) return;
    if (nextMonth < 1) {
      year.value = nextYear - 1;
      month.value = 12;
    } else if (nextMonth > 12) {
      year.value = nextYear + 1;
      month.value = 1;
    } else {
      year.value = nextYear;
      month.value = nextMonth;
    }
    _subscribeForSelectedMonth();
  }

  void previousMonth() => selectMonth(year.value, month.value - 1);

  void nextMonth() => selectMonth(year.value, month.value + 1);

  void jumpToCurrentMonth() {
    final now = DateTime.now().toUtc();
    selectMonth(now.year, now.month);
  }

  void setFlowMode(CashFlowMode mode) => flowMode.value = mode;

  void setBreakdownType(TransactionType type) => breakdownType.value = type;

  void refreshStream() => _subscribeForSelectedMonth();

  void _subscribeForSelectedMonth() {
    _streamSub?.cancel();
    _streamSub = null;

    if (!authController.isAuthenticated) {
      summary.value = null;
      isLoading.value = false;
      errorMessage.value = null;
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;

    final targetYear = year.value;
    final targetMonth = month.value;
    final window = ComputeMonthlySummaryUseCase.sixMonthWindow(
      targetYear,
      targetMonth,
    );

    _streamSub = watchTransactionsInRange(
      startInclusive: window.startInclusive,
      endExclusive: window.endExclusive,
    ).listen(
      (transactions) {
        summary.value = computeMonthlySummary(
          transactions: transactions,
          year: targetYear,
          month: targetMonth,
        );
        isLoading.value = false;
        errorMessage.value = null;
      },
      onError: (_) {
        isLoading.value = false;
        errorMessage.value = 'sync_error';
      },
    );
  }

  @override
  void onClose() {
    _streamSub?.cancel();
    _authWorker?.dispose();
    super.onClose();
  }
}
