import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_filter.dart';

/// Pure Dart port of `getExpenses` filtering, search, sorting, and filtered summary
/// from backend/src/controllers/expense.controller.js.
class FilterTransactionsUseCase {
  const FilterTransactionsUseCase();

  FilteredTransactionsResult call({
    required List<TransactionEntity> transactions,
    required TransactionFilter filter,
  }) {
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
          !filter.categories.contains(tx.category)) {
        return false;
      }
      if (filter.currency != null && tx.currency != filter.currency) {
        return false;
      }
      if (query.isNotEmpty) {
        final inTitle = tx.title.toLowerCase().contains(query);
        final inNotes = tx.notes.toLowerCase().contains(query);
        final inCategory = tx.category.value.toLowerCase().contains(query);
        if (!inTitle && !inNotes && !inCategory) return false;
      }
      final txDate = tx.date.toUtc();
      if (startUtc != null && txDate.isBefore(startUtc)) {
        return false;
      }
      if (endUtc != null && txDate.isAfter(endUtc)) {
        return false;
      }
      if (filter.minAmountUSD != null && tx.amountUSD < filter.minAmountUSD!) {
        return false;
      }
      if (filter.maxAmountUSD != null && tx.amountUSD > filter.maxAmountUSD!) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => _compare(a, b, filter.sort));

    double totalIncomeUSD = 0;
    double totalIncomeSYP = 0;
    double totalSpentUSD = 0;
    double totalSpentSYP = 0;

    for (final tx in filtered) {
      if (tx.isIncome) {
        totalIncomeUSD += tx.amountUSD;
        totalIncomeSYP += tx.amountSYP;
      } else {
        totalSpentUSD += tx.amountUSD;
        totalSpentSYP += tx.amountSYP;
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
        netBalanceUSD: CurrencyCalculator.round2(incUSD - expUSD),
        netBalanceSYP: incSYP - expSYP,
      ),
    );
  }

  int _compare(
    TransactionEntity a,
    TransactionEntity b,
    TransactionSort sort,
  ) {
    return switch (sort) {
      TransactionSort.dateDesc => _compareDateDesc(a, b),
      TransactionSort.dateAsc => _compareDateDesc(b, a),
      TransactionSort.amountDesc => b.amountUSD.compareTo(a.amountUSD),
      TransactionSort.amountAsc => a.amountUSD.compareTo(b.amountUSD),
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
