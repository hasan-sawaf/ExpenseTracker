import 'package:equatable/equatable.dart';
import 'package:expense_tracker/features/transactions/domain/entities/cash_wallet_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

class CategoryTotalEntity extends Equatable {
  const CategoryTotalEntity({
    required this.category,
    required this.totalUSD,
    required this.totalSYP,
    required this.count,
  });

  final TransactionCategory category;
  final double totalUSD;
  final int totalSYP;
  final int count;

  @override
  List<Object?> get props => [category, totalUSD, totalSYP, count];
}

class DailyFlowPointEntity extends Equatable {
  const DailyFlowPointEntity({
    required this.day,
    required this.isoDate,
    required this.incomeUSD,
    required this.spentUSD,
    required this.incomeSYP,
    required this.spentSYP,
  });

  final int day;
  final String isoDate;
  final double incomeUSD;
  final double spentUSD;
  final int incomeSYP;
  final int spentSYP;

  double get netUSD => double.parse((incomeUSD - spentUSD).toStringAsFixed(2));
  int get netSYP => incomeSYP - spentSYP;

  @override
  List<Object?> get props => [day, isoDate, incomeUSD, spentUSD, incomeSYP, spentSYP];
}

class MonthlyTrendPointEntity extends Equatable {
  const MonthlyTrendPointEntity({
    required this.year,
    required this.month,
    required this.incomeUSD,
    required this.spentUSD,
    required this.netUSD,
    required this.incomeSYP,
    required this.spentSYP,
    required this.netSYP,
  });

  final int year;
  final int month;
  final double incomeUSD;
  final double spentUSD;
  final double netUSD;
  final int incomeSYP;
  final int spentSYP;
  final int netSYP;

  @override
  List<Object?> get props => [
        year,
        month,
        incomeUSD,
        spentUSD,
        netUSD,
        incomeSYP,
        spentSYP,
        netSYP,
      ];
}

/// Complete analytics payload for a single (year, month), mirroring GET /expenses/summary.
class MonthlySummaryEntity extends Equatable {
  const MonthlySummaryEntity({
    required this.year,
    required this.month,
    required this.totalIncomeUSD,
    required this.totalIncomeSYP,
    required this.incomeCount,
    required this.totalSpentUSD,
    required this.totalSpentSYP,
    required this.expenseCount,
    required this.netBalanceUSD,
    required this.netBalanceSYP,
    required this.spentPercentage,
    required this.totalTransactions,
    required this.wallet,
    required this.usdIncomes,
    required this.dailyFlow,
    required this.monthlyTrend,
    required this.expenseByCategory,
    required this.incomeByCategory,
  });

  final int year;
  final int month;
  final double totalIncomeUSD;
  final int totalIncomeSYP;
  final int incomeCount;
  final double totalSpentUSD;
  final int totalSpentSYP;
  final int expenseCount;
  final double netBalanceUSD;
  final int netBalanceSYP;
  final double? spentPercentage;
  final int totalTransactions;
  final CashWalletEntity wallet;
  final List<TransactionEntity> usdIncomes;
  final List<DailyFlowPointEntity> dailyFlow;
  final List<MonthlyTrendPointEntity> monthlyTrend;
  final List<CategoryTotalEntity> expenseByCategory;
  final List<CategoryTotalEntity> incomeByCategory;

  @override
  List<Object?> get props => [
        year,
        month,
        totalIncomeUSD,
        totalIncomeSYP,
        incomeCount,
        totalSpentUSD,
        totalSpentSYP,
        expenseCount,
        netBalanceUSD,
        netBalanceSYP,
        spentPercentage,
        totalTransactions,
        wallet,
        usdIncomes,
        dailyFlow,
        monthlyTrend,
        expenseByCategory,
        incomeByCategory,
      ];
}
