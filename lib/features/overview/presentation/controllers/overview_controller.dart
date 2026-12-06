import 'dart:async';

import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/compute_monthly_summary_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';

/// GetX ViewModel for Overview & Flow Charts.
///
/// Subscribes to the signed-in user's 6-month reactive local Hive stream AND
/// recomputes live cross-currency summaries immediately whenever the active
/// SYP/USD rate changes. Strictly guarded by `sessionEpoch` & `uid` so stale
/// emissions can never bleed across accounts.
class OverviewController extends GetxController {
  OverviewController({
    required this.watchTransactionsInRange,
    required this.computeMonthlySummary,
    required this.authController,
    required this.settingsController,
  });

  final WatchTransactionsInRangeUseCase watchTransactionsInRange;
  final ComputeMonthlySummaryUseCase computeMonthlySummary;
  final AuthController authController;
  final AppSettingsController settingsController;

  final RxInt year = DateTime.now().toUtc().year.obs;
  final RxInt month = DateTime.now().toUtc().month.obs;
  final Rx<CashFlowMode> flowMode = CashFlowMode.daily.obs;
  final Rx<TransactionType> breakdownType = TransactionType.expense.obs;

  final RxBool isLoading = false.obs;
  final Rxn<MonthlySummaryEntity> summary = Rxn<MonthlySummaryEntity>();
  final RxnString errorMessage = RxnString();

  String? _activeUid;
  int _activeEpoch = 0;
  List<TransactionEntity> _latestTransactions = const [];
  StreamSubscription<List<TransactionEntity>>? _streamSub;
  Worker? _rateWorker;

  @override
  void onInit() {
    super.onInit();
    _rateWorker = ever(settingsController.settings, (_) {
      if (_activeUid != null && authController.uid == _activeUid) {
        _recomputeSummary();
      }
    });
  }

  /// Attaches this ViewModel exclusively to [uid] for [sessionEpoch].
  void attachForUser(String uid, int sessionEpoch) {
    _activeUid = uid;
    _activeEpoch = sessionEpoch;
    _subscribeForSelectedMonth();
  }

  /// Deterministically wipes all in-memory account state and cancels streams.
  void resetForAccountChange() {
    _activeEpoch++;
    _activeUid = null;
    _streamSub?.cancel();
    _streamSub = null;

    final now = DateTime.now().toUtc();
    year.value = now.year;
    month.value = now.month;
    flowMode.value = CashFlowMode.daily;
    breakdownType.value = TransactionType.expense;

    _latestTransactions = const [];
    summary.value = null;
    isLoading.value = false;
    errorMessage.value = null;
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

  void _recomputeSummary() {
    summary.value = computeMonthlySummary(
      transactions: _latestTransactions,
      year: year.value,
      month: month.value,
      currentRate: settingsController.dailyRate,
    );
  }

  void _subscribeForSelectedMonth() {
    _streamSub?.cancel();
    _streamSub = null;

    final uid = _activeUid;
    final epoch = _activeEpoch;
    if (uid == null || uid.isEmpty) {
      _latestTransactions = const [];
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
        if (_activeEpoch != epoch || _activeUid != uid) return;
        _latestTransactions = transactions;
        _recomputeSummary();
        isLoading.value = false;
        errorMessage.value = null;
      },
      onError: (_) {
        if (_activeEpoch != epoch || _activeUid != uid) return;
        isLoading.value = false;
        errorMessage.value = 'sync_error';
      },
    );
  }

  @override
  void onClose() {
    _streamSub?.cancel();
    _rateWorker?.dispose();
    super.onClose();
  }
}
