import 'dart:async';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_filter.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/filter_transactions_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';

/// GetX ViewModel for Transactions History, debounced search, advanced filters,
/// Overview breakdown drill-down, live exchange-rate summaries, and deletion.
///
/// Strictly guarded by `sessionEpoch` & `uid` so account switches never leak
/// transactions, filters, or search queries between users.
class TransactionsController extends GetxController {
  TransactionsController({
    required this.watchTransactions,
    required this.filterTransactions,
    required this.deleteTransaction,
    required this.deleteIncomeConversion,
    required this.authController,
    required this.settingsController,
  });

  final WatchTransactionsUseCase watchTransactions;
  final FilterTransactionsUseCase filterTransactions;
  final DeleteTransactionUseCase deleteTransaction;
  final DeleteIncomeConversionUseCase deleteIncomeConversion;
  final AuthController authController;
  final AppSettingsController settingsController;

  final RxBool isLoading = false.obs;
  final RxBool filtersExpanded = false.obs;
  final RxList<TransactionEntity> allTransactions = <TransactionEntity>[].obs;
  final RxList<TransactionEntity> filteredTransactions =
      <TransactionEntity>[].obs;
  final Rx<FilteredSummaryEntity> filteredSummary =
      FilteredSummaryEntity.empty.obs;
  final Rx<TransactionFilter> filter = const TransactionFilter().obs;
  final RxString searchText = ''.obs;
  final RxnString errorMessage = RxnString();
  final Rxn<ValidationException> lastValidationError =
      Rxn<ValidationException>();

  String? _activeUid;
  int _activeEpoch = 0;
  StreamSubscription<List<TransactionEntity>>? _streamSub;
  Worker? _searchDebounceWorker;
  Worker? _rateWorker;

  /// Count of active secondary filters (shown as badge on Filters button).
  int get activeSecondaryFilterCount {
    final f = filter.value;
    var count = 0;
    if (f.preset != DatePreset.all) count++;
    if (f.categories.isNotEmpty) count++;
    if (f.currency != null) count++;
    if (f.minAmountUSD != null || f.maxAmountUSD != null) count++;
    if (f.sort != TransactionSort.dateDesc) count++;
    return count;
  }

  @override
  void onInit() {
    super.onInit();
    _searchDebounceWorker = debounce<String>(
      searchText,
      (query) {
        if (_activeUid == null) return;
        filter.value = filter.value.copyWith(search: query);
        _recompute();
      },
      time: AppConstants.searchDebounce,
    );
    _rateWorker = ever(settingsController.settings, (_) {
      if (_activeUid != null && authController.uid == _activeUid) {
        _recompute();
      }
    });
  }

  /// Attaches this ViewModel exclusively to [uid] for [sessionEpoch].
  void attachForUser(String uid, int sessionEpoch) {
    _activeUid = uid;
    _activeEpoch = sessionEpoch;
    searchText.value = '';
    filter.value = const TransactionFilter();
    filtersExpanded.value = false;
    _subscribe();
  }

  /// Deterministically clears every transaction list, filter, search query,
  /// and active stream subscription on sign-out or account switch.
  void resetForAccountChange() {
    _activeEpoch++;
    _activeUid = null;
    _streamSub?.cancel();
    _streamSub = null;

    allTransactions.clear();
    filteredTransactions.clear();
    filteredSummary.value = FilteredSummaryEntity.empty;
    searchText.value = '';
    filter.value = const TransactionFilter();
    filtersExpanded.value = false;
    isLoading.value = false;
    errorMessage.value = null;
    lastValidationError.value = null;
  }

  void refreshStream({bool silent = false}) => _subscribe(silent: silent);

  void _subscribe({bool silent = false}) {
    _streamSub?.cancel();
    _streamSub = null;

    final uid = _activeUid;
    final epoch = _activeEpoch;
    if (uid == null || uid.isEmpty) {
      allTransactions.clear();
      filteredTransactions.clear();
      filteredSummary.value = FilteredSummaryEntity.empty;
      isLoading.value = false;
      errorMessage.value = null;
      return;
    }

    if (!silent || allTransactions.isEmpty) {
      isLoading.value = true;
    }
    errorMessage.value = null;

    _streamSub = watchTransactions().listen(
      (list) {
        if (_activeEpoch != epoch || _activeUid != uid) return;
        allTransactions.assignAll(list);
        _recompute();
        isLoading.value = false;
      },
      onError: (_) {
        if (_activeEpoch != epoch || _activeUid != uid) return;
        isLoading.value = false;
        errorMessage.value = 'sync_error';
      },
    );
  }

  void toggleFiltersPanel() => filtersExpanded.toggle();

  void setSearchQuery(String query) => searchText.value = query;

  void setTypeFilter(TransactionType? type) {
    filter.value = filter.value.copyWith(
      type: () => type,
      categories: type == TransactionType.expense ? const {} : null,
    );
    _recompute();
  }

  void toggleCategoryFilter(TransactionCategory category) {
    final next = Set<TransactionCategory>.of(filter.value.categories);
    if (!next.add(category)) {
      next.remove(category);
    }
    filter.value = filter.value.copyWith(categories: next);
    _recompute();
  }

  void clearCategoriesFilter() {
    filter.value = filter.value.copyWith(categories: const {});
    _recompute();
  }

  void setCurrencyFilter(CurrencyCode? currency) {
    filter.value = filter.value.copyWith(currency: () => currency);
    _recompute();
  }

  void setSort(TransactionSort sort) {
    filter.value = filter.value.copyWith(sort: sort);
    _recompute();
  }

  void setStartDate(DateTime? date) {
    filter.value = filter.value.copyWith(
      startDate: () => date?.toUtc(),
      preset: DatePreset.custom,
    );
    _recompute();
  }

  void setEndDate(DateTime? date) {
    filter.value = filter.value.copyWith(
      endDate: () => date?.toUtc(),
      preset: DatePreset.custom,
    );
    _recompute();
  }

  void setMinAmountUsd(double? minVal) {
    filter.value = filter.value.copyWith(minAmountUSD: () => minVal);
    _recompute();
  }

  void setMaxAmountUsd(double? maxVal) {
    filter.value = filter.value.copyWith(maxAmountUSD: () => maxVal);
    _recompute();
  }

  void selectDatePreset(DatePreset preset) {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);

    DateTime? start;
    DateTime? end;

    switch (preset) {
      case DatePreset.today:
        start = today;
        end = today;
      case DatePreset.week:
        final weekdayFromSunday = today.weekday % 7;
        start = today.subtract(Duration(days: weekdayFromSunday));
        end = today;
      case DatePreset.month:
        start = DateTime.utc(now.year, now.month, 1);
        end = DateTime.utc(now.year, now.month + 1, 0);
      case DatePreset.all:
      case DatePreset.custom:
        start = null;
        end = null;
    }

    filter.value = filter.value.copyWith(
      preset: preset,
      startDate: () => start,
      endDate: () => end,
    );
    _recompute();
  }

  /// Triggered when tapping an Income Source row on the Overview breakdown card.
  void drillDownCategory({
    required TransactionCategory category,
    required TransactionType type,
    required int year,
    required int month,
    BalancePeriodScope scope = BalancePeriodScope.month,
  }) {
    final (start, end, preset) = _dateWindowForScope(
      scope: scope,
      year: year,
      month: month,
    );
    searchText.value = '';
    filter.value = filter.value.copyWith(
      type: () => type,
      categories: {category},
      search: '',
      startDate: () => start,
      endDate: () => end,
      preset: preset,
    );
    _recompute();
  }

  /// Triggered when tapping a Top Spending row on the Overview breakdown card.
  void drillDownExpenseTitle({
    required String title,
    required int year,
    required int month,
    BalancePeriodScope scope = BalancePeriodScope.month,
  }) {
    final (start, end, preset) = _dateWindowForScope(
      scope: scope,
      year: year,
      month: month,
    );
    searchText.value = title;
    filter.value = filter.value.copyWith(
      type: () => TransactionType.expense,
      categories: const {},
      search: title,
      startDate: () => start,
      endDate: () => end,
      preset: preset,
    );
    _recompute();
  }

  (DateTime?, DateTime?, DatePreset) _dateWindowForScope({
    required BalancePeriodScope scope,
    required int year,
    required int month,
  }) {
    return switch (scope) {
      BalancePeriodScope.month => (
          DateTime.utc(year, month, 1),
          DateTime.utc(year, month + 1, 0),
          DatePreset.custom,
        ),
      BalancePeriodScope.year => (
          DateTime.utc(year, 1, 1),
          DateTime.utc(year, 12, 31),
          DatePreset.custom,
        ),
      BalancePeriodScope.allTime => (null, null, DatePreset.all),
    };
  }

  void resetFilters() {
    searchText.value = '';
    filter.value = const TransactionFilter();
    _recompute();
  }

  Future<bool> removeTransaction(String id) async {
    lastValidationError.value = null;
    errorMessage.value = null;
    try {
      await deleteTransaction(id);
      return true;
    } on ValidationException catch (e) {
      lastValidationError.value = e;
      errorMessage.value = e.message;
      return false;
    } catch (_) {
      errorMessage.value = 'delete_error';
      return false;
    }
  }

  Future<bool> removeConversion({
    required String transactionId,
    required String conversionId,
  }) async {
    try {
      await deleteIncomeConversion(
        transactionId: transactionId,
        conversionId: conversionId,
      );
      return true;
    } catch (_) {
      errorMessage.value = 'conversion_error';
      return false;
    }
  }

  TransactionEntity? findById(String id) {
    for (final tx in allTransactions) {
      if (tx.id == id) return tx;
    }
    return null;
  }

  void _recompute() {
    final res = filterTransactions(
      transactions: allTransactions,
      filter: filter.value,
      currentRate: settingsController.dailyRate,
    );
    filteredTransactions.assignAll(res.transactions);
    filteredSummary.value = res.summary;
  }

  @override
  void onClose() {
    _streamSub?.cancel();
    _searchDebounceWorker?.dispose();
    _rateWorker?.dispose();
    super.onClose();
  }
}
