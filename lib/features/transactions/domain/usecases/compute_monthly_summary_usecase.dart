import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/transactions/domain/entities/cash_wallet_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Pure Dart port of `getMonthlySummary` (backend/src/controllers/expense.controller.js).
/// Computes KPIs, Real Cash Wallets, Daily Flow, 6-Month Trend, Category Breakdowns,
/// and USD Incomes for a selected UTC (year, month).
class ComputeMonthlySummaryUseCase {
  const ComputeMonthlySummaryUseCase();

  /// Returns `[startOf6MonthWindow, startOfNextMonth)` in UTC for querying Firestore.
  static ({DateTime startInclusive, DateTime endExclusive}) sixMonthWindow(
    int year,
    int month,
  ) {
    return (
      startInclusive: DateTime.utc(year, month - 5, 1),
      endExclusive: DateTime.utc(year, month + 1, 1),
    );
  }

  MonthlySummaryEntity call({
    required List<TransactionEntity> transactions,
    required int year,
    required int month,
  }) {
    final startOfMonth = DateTime.utc(year, month, 1);
    final startOfNextMonth = DateTime.utc(year, month + 1, 1);
    final daysInMonth = DateTime.utc(year, month + 1, 0).day;

    // 1. Filter current month docs (sorted date desc)
    final monthDocs = transactions
        .where(
          (tx) =>
              !tx.date.toUtc().isBefore(startOfMonth) &&
              tx.date.toUtc().isBefore(startOfNextMonth),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // 2. Initialize contiguous daily flow map
    final dailyIncomeUsd = List<double>.filled(daysInMonth + 1, 0);
    final dailySpentUsd = List<double>.filled(daysInMonth + 1, 0);
    final dailyIncomeSyp = List<double>.filled(daysInMonth + 1, 0);
    final dailySpentSyp = List<double>.filled(daysInMonth + 1, 0);

    // 3. Accumulators for totals, categories, and physical cash wallets
    double totalIncomeUSD = 0;
    double totalIncomeSYP = 0;
    int incomeCount = 0;

    double totalSpentUSD = 0;
    double totalSpentSYP = 0;
    int expenseCount = 0;

    double usdIncomeTotal = 0;
    double sypIncomeTotal = 0;
    double convertedUSD = 0;
    int convertedSYP = 0;
    double usdExpensesTotal = 0;
    double sypExpensesTotal = 0;

    final usdIncomes = <TransactionEntity>[];
    final expenseCatAgg = <TransactionCategory, _CatAcc>{};
    final incomeCatAgg = <TransactionCategory, _CatAcc>{};

    for (final tx in monthDocs) {
      final day = tx.date.toUtc().day;
      if (tx.isIncome) {
        totalIncomeUSD += tx.amountUSD;
        totalIncomeSYP += tx.amountSYP;
        incomeCount++;

        dailyIncomeUsd[day] += tx.amountUSD;
        dailyIncomeSyp[day] += tx.amountSYP;

        final acc = incomeCatAgg.putIfAbsent(tx.category, _CatAcc.new);
        acc.totalUSD += tx.amountUSD;
        acc.totalSYP += tx.amountSYP;
        acc.count++;

        if (tx.currency == CurrencyCode.usd) {
          usdIncomeTotal += tx.amount;
          convertedUSD += tx.convertedUSD;
          convertedSYP += tx.convertedSYP;
          usdIncomes.add(tx);
        } else {
          sypIncomeTotal += tx.amount;
        }
      } else {
        totalSpentUSD += tx.amountUSD;
        totalSpentSYP += tx.amountSYP;
        expenseCount++;

        dailySpentUsd[day] += tx.amountUSD;
        dailySpentSyp[day] += tx.amountSYP;

        final acc = expenseCatAgg.putIfAbsent(tx.category, _CatAcc.new);
        acc.totalUSD += tx.amountUSD;
        acc.totalSYP += tx.amountSYP;
        acc.count++;

        if (tx.currency == CurrencyCode.usd) {
          usdExpensesTotal += tx.amount;
        } else {
          sypExpensesTotal += tx.amount;
        }
      }
    }

    final roundedIncomeUSD = CurrencyCalculator.round2(totalIncomeUSD);
    final roundedIncomeSYP = totalIncomeSYP.round();
    final roundedSpentUSD = CurrencyCalculator.round2(totalSpentUSD);
    final roundedSpentSYP = totalSpentSYP.round();
    final netBalanceUSD =
        CurrencyCalculator.round2(roundedIncomeUSD - roundedSpentUSD);
    final netBalanceSYP = roundedIncomeSYP - roundedSpentSYP;
    final spentPercentage = roundedIncomeUSD > 0
        ? CurrencyCalculator.round1((roundedSpentUSD / roundedIncomeUSD) * 100)
        : null;

    // 4. Build contiguous daily flow list
    final dailyFlow = List<DailyFlowPointEntity>.generate(daysInMonth, (index) {
      final day = index + 1;
      final date = DateTime.utc(year, month, day);
      return DailyFlowPointEntity(
        day: day,
        isoDate: AppFormatters.toIsoDateOnly(date),
        incomeUSD: CurrencyCalculator.round2(dailyIncomeUsd[day]),
        spentUSD: CurrencyCalculator.round2(dailySpentUsd[day]),
        incomeSYP: dailyIncomeSyp[day].round(),
        spentSYP: dailySpentSyp[day].round(),
      );
    });

    // 5. Build contiguous 6-month trend ending at (year, month)
    final trendBuckets = <(int, int), _MonthAcc>{};
    final window = sixMonthWindow(year, month);
    for (final tx in transactions) {
      final utc = tx.date.toUtc();
      if (utc.isBefore(window.startInclusive) ||
          !utc.isBefore(window.endExclusive)) {
        continue;
      }
      final acc = trendBuckets.putIfAbsent((utc.year, utc.month), _MonthAcc.new);
      if (tx.isIncome) {
        acc.incomeUSD += tx.amountUSD;
        acc.incomeSYP += tx.amountSYP;
      } else {
        acc.spentUSD += tx.amountUSD;
        acc.spentSYP += tx.amountSYP;
      }
    }

    final monthlyTrend = <MonthlyTrendPointEntity>[];
    for (int offset = 5; offset >= 0; offset--) {
      final d = DateTime.utc(year, month - offset, 1);
      final acc = trendBuckets[(d.year, d.month)];
      final incUSD = CurrencyCalculator.round2(acc?.incomeUSD ?? 0);
      final expUSD = CurrencyCalculator.round2(acc?.spentUSD ?? 0);
      final incSYP = (acc?.incomeSYP ?? 0).round();
      final expSYP = (acc?.spentSYP ?? 0).round();

      monthlyTrend.add(
        MonthlyTrendPointEntity(
          year: d.year,
          month: d.month,
          incomeUSD: incUSD,
          spentUSD: expUSD,
          netUSD: CurrencyCalculator.round2(incUSD - expUSD),
          incomeSYP: incSYP,
          spentSYP: expSYP,
          netSYP: incSYP - expSYP,
        ),
      );
    }

    // 6. Real physical Cash Wallets
    final wallet = CashWalletEntity(
      usdIncomeTotal: CurrencyCalculator.round2(usdIncomeTotal),
      sypIncomeTotal: sypIncomeTotal.round(),
      convertedUSD: CurrencyCalculator.round2(convertedUSD),
      convertedSYP: convertedSYP,
      remainingUnconvertedUSD:
          CurrencyCalculator.round2(usdIncomeTotal - convertedUSD),
      usdExpensesTotal: CurrencyCalculator.round2(usdExpensesTotal),
      sypExpensesTotal: sypExpensesTotal.round(),
      walletUSD: CurrencyCalculator.round2(
        usdIncomeTotal - convertedUSD - usdExpensesTotal,
      ),
      walletSYP: (sypIncomeTotal + convertedSYP - sypExpensesTotal).round(),
    );

    return MonthlySummaryEntity(
      year: year,
      month: month,
      totalIncomeUSD: roundedIncomeUSD,
      totalIncomeSYP: roundedIncomeSYP,
      incomeCount: incomeCount,
      totalSpentUSD: roundedSpentUSD,
      totalSpentSYP: roundedSpentSYP,
      expenseCount: expenseCount,
      netBalanceUSD: netBalanceUSD,
      netBalanceSYP: netBalanceSYP,
      spentPercentage: spentPercentage,
      totalTransactions: incomeCount + expenseCount,
      wallet: wallet,
      usdIncomes: usdIncomes,
      dailyFlow: dailyFlow,
      monthlyTrend: monthlyTrend,
      expenseByCategory: _toSortedCategoryList(expenseCatAgg),
      incomeByCategory: _toSortedCategoryList(incomeCatAgg),
    );
  }

  List<CategoryTotalEntity> _toSortedCategoryList(
    Map<TransactionCategory, _CatAcc> map,
  ) {
    final list = map.entries
        .map(
          (e) => CategoryTotalEntity(
            category: e.key,
            totalUSD: CurrencyCalculator.round2(e.value.totalUSD),
            totalSYP: e.value.totalSYP.round(),
            count: e.value.count,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalUSD.compareTo(a.totalUSD));
    return list;
  }
}

class _CatAcc {
  double totalUSD = 0;
  double totalSYP = 0;
  int count = 0;
}

class _MonthAcc {
  double incomeUSD = 0;
  double spentUSD = 0;
  double incomeSYP = 0;
  double spentSYP = 0;
}
