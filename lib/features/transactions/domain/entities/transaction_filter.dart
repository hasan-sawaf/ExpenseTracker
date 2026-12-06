import 'package:equatable/equatable.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Combinable query filters for the Transactions History screen.
class TransactionFilter extends Equatable {
  const TransactionFilter({
    this.type,
    this.categories = const {},
    this.currency,
    this.search = '',
    this.startDate,
    this.endDate,
    this.minAmountUSD,
    this.maxAmountUSD,
    this.sort = TransactionSort.dateDesc,
    this.preset = DatePreset.all,
  });

  final TransactionType? type;
  final Set<TransactionCategory> categories;
  final CurrencyCode? currency;
  final String search;
  final DateTime? startDate;
  final DateTime? endDate;
  final double? minAmountUSD;
  final double? maxAmountUSD;
  final TransactionSort sort;
  final DatePreset preset;

  /// Number of active advanced filters (mirrors `updateActiveFiltersBadge` in ui.js).
  int get activeAdvancedFilterCount {
    var count = 0;
    if (categories.isNotEmpty) count++;
    if (currency != null) count++;
    if (startDate != null) count++;
    if (endDate != null) count++;
    if (minAmountUSD != null) count++;
    if (maxAmountUSD != null) count++;
    if (sort != TransactionSort.dateDesc) count++;
    return count;
  }

  TransactionFilter copyWith({
    TransactionType? Function()? type,
    Set<TransactionCategory>? categories,
    CurrencyCode? Function()? currency,
    String? search,
    DateTime? Function()? startDate,
    DateTime? Function()? endDate,
    double? Function()? minAmountUSD,
    double? Function()? maxAmountUSD,
    TransactionSort? sort,
    DatePreset? preset,
  }) {
    return TransactionFilter(
      type: type != null ? type() : this.type,
      categories: categories ?? this.categories,
      currency: currency != null ? currency() : this.currency,
      search: search ?? this.search,
      startDate: startDate != null ? startDate() : this.startDate,
      endDate: endDate != null ? endDate() : this.endDate,
      minAmountUSD: minAmountUSD != null ? minAmountUSD() : this.minAmountUSD,
      maxAmountUSD: maxAmountUSD != null ? maxAmountUSD() : this.maxAmountUSD,
      sort: sort ?? this.sort,
      preset: preset ?? this.preset,
    );
  }

  @override
  List<Object?> get props => [
        type,
        categories,
        currency,
        search,
        startDate,
        endDate,
        minAmountUSD,
        maxAmountUSD,
        sort,
        preset,
      ];
}

class FilteredSummaryEntity extends Equatable {
  const FilteredSummaryEntity({
    required this.totalIncomeUSD,
    required this.totalIncomeSYP,
    required this.totalSpentUSD,
    required this.totalSpentSYP,
    required this.netBalanceUSD,
    required this.netBalanceSYP,
  });

  static const FilteredSummaryEntity empty = FilteredSummaryEntity(
    totalIncomeUSD: 0,
    totalIncomeSYP: 0,
    totalSpentUSD: 0,
    totalSpentSYP: 0,
    netBalanceUSD: 0,
    netBalanceSYP: 0,
  );

  final double totalIncomeUSD;
  final int totalIncomeSYP;
  final double totalSpentUSD;
  final int totalSpentSYP;
  final double netBalanceUSD;
  final int netBalanceSYP;

  @override
  List<Object?> get props => [
        totalIncomeUSD,
        totalIncomeSYP,
        totalSpentUSD,
        totalSpentSYP,
        netBalanceUSD,
        netBalanceSYP,
      ];
}

class FilteredTransactionsResult extends Equatable {
  const FilteredTransactionsResult({
    required this.transactions,
    required this.summary,
  });

  final List<TransactionEntity> transactions;
  final FilteredSummaryEntity summary;

  @override
  List<Object?> get props => [transactions, summary];
}
