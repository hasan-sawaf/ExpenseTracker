import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_filter.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/compute_monthly_summary_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/filter_transactions_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/validate_transaction_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyCalculator', () {
    test('calculates USD -> SYP snapshot accurately', () {
      final res = CurrencyCalculator.calculate(
        amount: 100,
        currency: CurrencyCode.usd,
        exchangeRate: 15000,
      );
      expect(res.amountUSD, 100.0);
      expect(res.amountSYP, 1500000.0);
    });

    test('calculates SYP -> USD snapshot accurately', () {
      final res = CurrencyCalculator.calculate(
        amount: 300000,
        currency: CurrencyCode.syp,
        exchangeRate: 15000,
      );
      expect(res.amountSYP, 300000.0);
      expect(res.amountUSD, 20.0);
    });
  });

  group('ComputeMonthlySummaryUseCase (Cash Wallets vs Net Balance)', () {
    const computeSummary = ComputeMonthlySummaryUseCase();

    test('computes physical USD/SYP cash wallets after partial conversion', () {
      final salary = TransactionEntity(
        id: '1',
        title: 'Monthly Salary',
        type: TransactionType.income,
        amount: 1000,
        currency: CurrencyCode.usd,
        exchangeRate: 15000,
        amountUSD: 1000,
        amountSYP: 15000000,
        category: TransactionCategory.salary,
        date: DateTime.utc(2026, 12, 1),
        conversions: [
          ConversionEntity(
            id: 'c1',
            usdAmount: 400,
            exchangeRate: 15200,
            sypAmount: 6080000,
            date: DateTime.utc(2026, 12, 2),
          ),
        ],
      );

      final sypGroceries = TransactionEntity(
        id: '2',
        title: 'Groceries',
        type: TransactionType.expense,
        amount: 1500000,
        currency: CurrencyCode.syp,
        exchangeRate: 15000,
        amountUSD: 100,
        amountSYP: 1500000,
        category: TransactionCategory.food,
        date: DateTime.utc(2026, 12, 3),
      );

      final usdInternet = TransactionEntity(
        id: '3',
        title: 'Cloud Hosting',
        type: TransactionType.expense,
        amount: 50,
        currency: CurrencyCode.usd,
        exchangeRate: 15000,
        amountUSD: 50,
        amountSYP: 750000,
        category: TransactionCategory.utilities,
        date: DateTime.utc(2026, 12, 4),
      );

      final summary = computeSummary(
        transactions: [salary, sypGroceries, usdInternet],
        year: 2026,
        month: 12,
      );

      // Accounting Net Balance
      expect(summary.totalIncomeUSD, 1000);
      expect(summary.totalSpentUSD, 150);
      expect(summary.netBalanceUSD, 850);
      expect(summary.spentPercentage, 15.0);

      // Real Cash Wallets:
      // USD Cash = 1000 - 400 converted - 50 USD expense = 550
      // SYP Cash = 0 SYP income + 6,080,000 converted - 1,500,000 SYP expense = 4,580,000
      expect(summary.wallet.walletUSD, 550);
      expect(summary.wallet.walletSYP, 4580000);
      expect(summary.wallet.remainingUnconvertedUSD, 600);
      expect(summary.dailyFlow.length, 31);
      expect(summary.monthlyTrend.length, 6);
    });
  });

  group('ValidateTransactionUseCase', () {
    const validator = ValidateTransactionUseCase();

    test('requires title for expenses and strips title for incomes', () {
      final blankExpense = TransactionEntity(
        id: '',
        title: '   ',
        type: TransactionType.expense,
        amount: 25,
        currency: CurrencyCode.usd,
        exchangeRate: 15000,
        amountUSD: 25,
        amountSYP: 375000,
        category: TransactionCategory.food,
        date: DateTime.utc(2026, 12, 1),
      );
      expect(
        () => validator.validateAndNormalize(blankExpense),
        throwsA(isA<ValidationException>()),
      );

      final incomeNoTitle = TransactionEntity(
        id: '',
        title: '',
        type: TransactionType.income,
        amount: 500,
        currency: CurrencyCode.usd,
        exchangeRate: 15000,
        amountUSD: 500,
        amountSYP: 7500000,
        category: TransactionCategory.salary,
        date: DateTime.utc(2026, 12, 1),
      );
      final normalized = validator.validateAndNormalize(incomeNoTitle);
      expect(normalized.title, isEmpty);
      expect(normalized.amountSYP, 7500000);
    });

    test('blocks conversions exceeding income amount', () {
      final income = TransactionEntity(
        id: '1',
        title: 'Freelance',
        type: TransactionType.income,
        amount: 500,
        currency: CurrencyCode.usd,
        exchangeRate: 15000,
        amountUSD: 500,
        amountSYP: 7500000,
        category: TransactionCategory.freelance,
        date: DateTime.utc(2026, 12, 1),
      );

      expect(
        () => validator.validateNewConversion(
          income: income,
          conversion: ConversionEntity(
            id: '',
            usdAmount: 501,
            exchangeRate: 15000,
            sypAmount: 7515000,
            date: DateTime.utc(2026, 12, 2),
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('FilterTransactionsUseCase', () {
    const filterUseCase = FilterTransactionsUseCase();

    test('filters by case-insensitive search and computes filtered summary', () {
      final txs = [
        TransactionEntity(
          id: '1',
          title: 'Damascus Taxi',
          type: TransactionType.expense,
          amount: 10,
          currency: CurrencyCode.usd,
          exchangeRate: 15000,
          amountUSD: 10,
          amountSYP: 150000,
          category: TransactionCategory.transport,
          date: DateTime.utc(2026, 12, 5),
        ),
        TransactionEntity(
          id: '2',
          title: 'Lunch',
          type: TransactionType.expense,
          amount: 20,
          currency: CurrencyCode.usd,
          exchangeRate: 15000,
          amountUSD: 20,
          amountSYP: 300000,
          category: TransactionCategory.food,
          date: DateTime.utc(2026, 12, 6),
        ),
      ];

      final res = filterUseCase(
        transactions: txs,
        filter: const TransactionFilter(search: 'taxi'),
      );

      expect(res.transactions.length, 1);
      expect(res.transactions.first.id, '1');
      expect(res.summary.totalSpentUSD, 10);
      expect(res.summary.netBalanceUSD, -10);
    });
  });
}
