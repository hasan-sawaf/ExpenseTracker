import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/transactions/domain/entities/cash_wallet_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Computes Monthly KPIs, Current In-Hand USD/SYP Wallets (accounting for any
/// recorded USD -> SYP exchanges), Daily Flow, 6-Month Trend, Breakdowns, and
/// USD Income conversion tracking.
///
/// Every unconverted cross-currency valuation uses [currentRate] dynamically.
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
    BalancePeriodScope scope = BalancePeriodScope.month,
    double currentRate = AppConstants.defaultExchangeRate,
  }) {
    final rate =
        currentRate > 0 ? currentRate : AppConstants.defaultExchangeRate;
    final startOfMonth = DateTime.utc(year, month, 1);
    final startOfNextMonth = DateTime.utc(year, month + 1, 1);
    final startOfYear = DateTime.utc(year, 1, 1);
    final startOfNextYear = DateTime.utc(year + 1, 1, 1);
    final daysInMonth = DateTime.utc(year, month + 1, 0).day;

    // 1. Filter period docs according to the active scope (sorted date desc)
    final periodDocs = (switch (scope) {
      BalancePeriodScope.month => transactions.where(
          (tx) =>
              !tx.date.toUtc().isBefore(startOfMonth) &&
              tx.date.toUtc().isBefore(startOfNextMonth),
        ),
      BalancePeriodScope.year => transactions.where(
          (tx) =>
              !tx.date.toUtc().isBefore(startOfYear) &&
              tx.date.toUtc().isBefore(startOfNextYear),
        ),
      BalancePeriodScope.allTime => transactions,
    })
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // 2. Initialize contiguous daily flow buffers (populated for Month scope)
    final dailyIncomeUsd = List<double>.filled(daysInMonth + 1, 0);
    final dailySpentUsd = List<double>.filled(daysInMonth + 1, 0);
    final dailyIncomeSyp = List<double>.filled(daysInMonth + 1, 0);
    final dailySpentSyp = List<double>.filled(daysInMonth + 1, 0);

    // 3. Accumulators (unrounded during summation to prevent rounding drift)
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
    final expenseTitleAgg = <String, _BreakdownAcc>{};
    final incomeCatAgg = <TransactionCategory, _BreakdownAcc>{};

    for (final tx in periodDocs) {
      final utc = tx.date.toUtc();
      final day = utc.day;
      final isSelectedMonth =
          scope == BalancePeriodScope.month && day >= 1 && day <= daysInMonth;
      final txUsd = tx.exactUsd(rate);
      final txSyp = tx.exactSyp(rate);

      if (tx.isIncome) {
        totalIncomeUSD += txUsd;
        totalIncomeSYP += txSyp;
        incomeCount++;

        if (isSelectedMonth) {
          dailyIncomeUsd[day] += txUsd;
          dailyIncomeSyp[day] += txSyp;
        }

        final cat = tx.incomeCategory;
        final acc = incomeCatAgg.putIfAbsent(
          cat,
          () => _BreakdownAcc(label: cat.value),
        );
        acc.totalUSD += txUsd;
        acc.totalSYP += txSyp;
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
        totalSpentUSD += txUsd;
        totalSpentSYP += txSyp;
        expenseCount++;

        if (isSelectedMonth) {
          dailySpentUsd[day] += txUsd;
          dailySpentSyp[day] += txSyp;
        }

        final rawTitle = tx.title.trim();
        final normalizedKey = rawTitle.isEmpty
            ? 'other'
            : rawTitle.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
        final acc = expenseTitleAgg.putIfAbsent(
          normalizedKey,
          () => _BreakdownAcc(label: rawTitle.isEmpty ? 'Other' : rawTitle),
        );
        acc.totalUSD += txUsd;
        acc.totalSYP += txSyp;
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
        CurrencyCalculator.round2(totalIncomeUSD - totalSpentUSD);
    final netBalanceSYP = (totalIncomeSYP - totalSpentSYP).round();
    final spentPercentage = totalIncomeSYP > 0
        ? CurrencyCalculator.round1((totalSpentSYP / totalIncomeSYP) * 100)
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

    // 5. Build contiguous monthly trend adapted to the active scope
    final trendBuckets = <(int, int), _MonthAcc>{};
    final List<DateTime> trendMonths;
    switch (scope) {
      case BalancePeriodScope.month:
        trendMonths = List<DateTime>.generate(
          6,
          (i) => DateTime.utc(year, month - (5 - i), 1),
        );
      case BalancePeriodScope.year:
        trendMonths = List<DateTime>.generate(
          12,
          (i) => DateTime.utc(year, i + 1, 1),
        );
      case BalancePeriodScope.allTime:
        if (periodDocs.isEmpty) {
          trendMonths = List<DateTime>.generate(
            6,
            (i) => DateTime.utc(year, month - (5 - i), 1),
          );
        } else {
          // periodDocs is sorted newest-first
          final latestUtc = periodDocs.first.date.toUtc();
          final earliestUtc = periodDocs.last.date.toUtc();
          final spanMonths = ((latestUtc.year - earliestUtc.year) * 12) +
              (latestUtc.month - earliestUtc.month) +
              1;
          final bucketCount = spanMonths.clamp(6, 12);
          trendMonths = List<DateTime>.generate(
            bucketCount,
            (i) => DateTime.utc(
              latestUtc.year,
              latestUtc.month - (bucketCount - 1 - i),
              1,
            ),
          );
        }
    }

    final trendStart = trendMonths.first;
    final trendEndExclusive = DateTime.utc(
      trendMonths.last.year,
      trendMonths.last.month + 1,
      1,
    );
    for (final tx in transactions) {
      final utc = tx.date.toUtc();
      if (utc.isBefore(trendStart) || !utc.isBefore(trendEndExclusive)) {
        continue;
      }
      final txUsd = tx.exactUsd(rate);
      final txSyp = tx.exactSyp(rate);
      final acc = trendBuckets.putIfAbsent((utc.year, utc.month), _MonthAcc.new);
      if (tx.isIncome) {
        acc.incomeUSD += txUsd;
        acc.incomeSYP += txSyp;
      } else {
        acc.spentUSD += txUsd;
        acc.spentSYP += txSyp;
      }
    }

    final monthlyTrend = <MonthlyTrendPointEntity>[
      for (final d in trendMonths)
        () {
          final acc = trendBuckets[(d.year, d.month)];
          final rawIncUSD = acc?.incomeUSD ?? 0;
          final rawExpUSD = acc?.spentUSD ?? 0;
          final rawIncSYP = acc?.incomeSYP ?? 0;
          final rawExpSYP = acc?.spentSYP ?? 0;
          return MonthlyTrendPointEntity(
            year: d.year,
            month: d.month,
            incomeUSD: CurrencyCalculator.round2(rawIncUSD),
            spentUSD: CurrencyCalculator.round2(rawExpUSD),
            netUSD: CurrencyCalculator.round2(rawIncUSD - rawExpUSD),
            incomeSYP: rawIncSYP.round(),
            spentSYP: rawExpSYP.round(),
            netSYP: (rawIncSYP - rawExpSYP).round(),
          );
        }(),
    ];

    // 6. Current Cash Balances in Hand per Currency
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

    final expenseBreakdown = expenseTitleAgg.entries
        .map(
          (e) => BreakdownItemEntity(
            key: e.key,
            label: e.value.label,
            totalUSD: CurrencyCalculator.round2(e.value.totalUSD),
            totalSYP: e.value.totalSYP.round(),
            count: e.value.count,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalSYP.compareTo(a.totalSYP));

    final incomeBreakdown = incomeCatAgg.entries
        .map(
          (e) => BreakdownItemEntity(
            key: e.key.value,
            label: e.key.value,
            category: e.key,
            totalUSD: CurrencyCalculator.round2(e.value.totalUSD),
            totalSYP: e.value.totalSYP.round(),
            count: e.value.count,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalSYP.compareTo(a.totalSYP));

    return MonthlySummaryEntity(
      year: year,
      month: month,
      scope: scope,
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
      expenseBreakdown: expenseBreakdown,
      incomeBreakdown: incomeBreakdown,
    );
  }
}

class _BreakdownAcc {
  _BreakdownAcc({required this.label});

  final String label;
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
