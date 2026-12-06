import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_filter.dart';

/// Pure domain filtering, search, sorting, and live-rate filtered summary.
class FilterTransactionsUseCase {
  const FilterTransactionsUseCase();

  FilteredTransactionsResult call({
    required List<TransactionEntity> transactions,
    required TransactionFilter filter,
    double currentRate = AppConstants.defaultExchangeRate,
  }) {
    final rate =
        currentRate > 0 ? currentRate : AppConstants.defaultExchangeRate;
    final query = filter.search.trim().toLowerCase();
    final startUtc = filter.startDate != null
        ? DateTime.utc(
            filter.startDate!.year,
            filter.startDate!.month,
            filter.startDate!.day,
          )
        : null;
    final endUtc = filter.endDate != null
        ? DateTime.utc(
            filter.endDate!.year,
            filter.endDate!.month,
            filter.endDate!.day,
            23,
            59,
            59,
            999,
          )
        : null;

    final filtered = transactions.where((tx) {
      if (filter.type != null && tx.type != filter.type) {
        return false;
      }
      if (filter.categories.isNotEmpty &&
          (tx.category == null || !filter.categories.contains(tx.category))) {
        return false;
      }
      if (filter.currency != null && tx.currency != filter.currency) {
        return false;
      }
      if (query.isNotEmpty) {
        final inTitle = tx.title.toLowerCase().contains(query);
        final inNotes = tx.notes.toLowerCase().contains(query);
        final inCategory =
            tx.category?.value.toLowerCase().contains(query) ?? false;
        if (!inTitle && !inNotes && !inCategory) return false;
      }
      final txDate = tx.date.toUtc();
      if (startUtc != null && txDate.isBefore(startUtc)) {
        return false;
      }
      if (endUtc != null && txDate.isAfter(endUtc)) {
        return false;
      }
      final liveUsd = tx.valueInUsd(rate);
      if (filter.minAmountUSD != null && liveUsd < filter.minAmountUSD!) {
        return false;
      }
      if (filter.maxAmountUSD != null && liveUsd > filter.maxAmountUSD!) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => _compare(a, b, filter.sort, rate));

    double totalIncomeUSD = 0;
    double totalIncomeSYP = 0;
    double totalSpentUSD = 0;
    double totalSpentSYP = 0;

    for (final tx in filtered) {
      final txUsd = tx.exactUsd(rate);
      final txSyp = tx.exactSyp(rate);
      if (tx.isIncome) {
        totalIncomeUSD += txUsd;
        totalIncomeSYP += txSyp;
      } else {
        totalSpentUSD += txUsd;
        totalSpentSYP += txSyp;
      }
    }

    final incUSD = CurrencyCalculator.round2(totalIncomeUSD);
    final expUSD = CurrencyCalculator.round2(totalSpentUSD);
    final incSYP = totalIncomeSYP.round();
    final expSYP = totalSpentSYP.round();

    return FilteredTransactionsResult(
      transactions: filtered,
      summary: FilteredSummaryEntity(
        totalIncomeUSD: incUSD,
        totalIncomeSYP: incSYP,
        totalSpentUSD: expUSD,
        totalSpentSYP: expSYP,
        netBalanceUSD: CurrencyCalculator.round2(totalIncomeUSD - totalSpentUSD),
        netBalanceSYP: (totalIncomeSYP - totalSpentSYP).round(),
      ),
    );
  }

  int _compare(
    TransactionEntity a,
    TransactionEntity b,
    TransactionSort sort,
    double currentRate,
  ) {
    return switch (sort) {
      TransactionSort.dateDesc => _compareDateDesc(a, b),
      TransactionSort.dateAsc => _compareDateDesc(b, a),
      TransactionSort.amountDesc =>
        b.exactSyp(currentRate).compareTo(a.exactSyp(currentRate)),
      TransactionSort.amountAsc =>
        a.exactSyp(currentRate).compareTo(b.exactSyp(currentRate)),
    };
  }

  int _compareDateDesc(TransactionEntity a, TransactionEntity b) {
    final dateCmp = b.date.compareTo(a.date);
    if (dateCmp != 0) return dateCmp;
    final aCreated = a.createdAt ?? a.date;
    final bCreated = b.createdAt ?? b.date;
    return bCreated.compareTo(aCreated);
  }
}
