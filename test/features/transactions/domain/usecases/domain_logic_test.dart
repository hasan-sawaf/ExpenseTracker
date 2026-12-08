import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/utils/thousands_separator_input_formatter.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_filter.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/compute_monthly_summary_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/filter_transactions_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/validate_transaction_usecase.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyCalculator', () {
    test('calculates USD -> SYP conversion accurately at current rate', () {
      final res = CurrencyCalculator.calculate(
        amount: 100,
        currency: CurrencyCode.usd,
        exchangeRate: 15000,
      );
      expect(res.amountUSD, 100.0);
      expect(res.amountSYP, 1500000.0);
    });

    test('calculates SYP -> USD conversion accurately at current rate', () {
      final res = CurrencyCalculator.calculate(
        amount: 300000,
        currency: CurrencyCode.syp,
        exchangeRate: 15000,
      );
      expect(res.amountSYP, 300000.0);
      expect(res.amountUSD, 20.0);
    });
  });

  group('Native-Currency Valuation & USD Partial Cash Exchanges', () {
    const computeSummary = ComputeMonthlySummaryUseCase();
    const filterUseCase = FilterTransactionsUseCase();

    test(
      'fixed 150,000 SYP income revalues from \$10.00 at 15,000 to \$9.74 at 15,400 everywhere',
      () {
        final sypIncome = TransactionEntity(
          id: 'syp-1',
          type: TransactionType.income,
          amount: 150000,
          currency: CurrencyCode.syp,
          category: TransactionCategory.salary,
          date: DateTime.utc(2026, 12, 6),
        );

        expect(sypIncome.valueInSyp(15000), 150000);
        expect(sypIncome.valueInUsd(15000), 10.0);

        expect(sypIncome.valueInSyp(15400), 150000);
        expect(sypIncome.valueInUsd(15400), 9.74);

        final summaryAt15400 = computeSummary(
          transactions: [sypIncome],
          year: 2026,
          month: 12,
          currentRate: 15400,
        );
        expect(summaryAt15400.wallet.walletSYP, 150000);
        expect(summaryAt15400.wallet.combinedBalanceInSyp(15400), 150000);
        expect(summaryAt15400.wallet.combinedBalanceInUsd(15400), 9.74);
        expect(summaryAt15400.totalIncomeUSD, 9.74);
        expect(summaryAt15400.totalIncomeSYP, 150000);
        expect(summaryAt15400.netBalanceUSD, 9.74);

        final filteredAt15400 = filterUseCase(
          transactions: [sypIncome],
          filter: const TransactionFilter(),
          currentRate: 15400,
        );
        expect(filteredAt15400.summary.totalIncomeUSD, 9.74);
        expect(filteredAt15400.summary.totalIncomeSYP, 150000);
      },
    );

    test(
      'unconverted \$180 USD income revalues from 2,700,000 SYP at 15,000 to 2,772,000 SYP at 15,400',
      () {
        final usdIncome = TransactionEntity(
          id: 'usd-1',
          type: TransactionType.income,
          amount: 180,
          currency: CurrencyCode.usd,
          category: TransactionCategory.salary,
          date: DateTime.utc(2026, 12, 6),
        );

        expect(usdIncome.valueInUsd(15000), 180.0);
        expect(usdIncome.valueInSyp(15000), 2700000);

        expect(usdIncome.valueInUsd(15400), 180.0);
        expect(usdIncome.valueInSyp(15400), 2772000);

        final summaryAt15400 = computeSummary(
          transactions: [usdIncome],
          year: 2026,
          month: 12,
          currentRate: 15400,
        );
        expect(summaryAt15400.wallet.walletUSD, 180.0);
        expect(summaryAt15400.wallet.walletSYP, 0);
        expect(summaryAt15400.wallet.combinedBalanceInSyp(15400), 2772000);
        expect(summaryAt15400.totalIncomeSYP, 2772000);
        expect(summaryAt15400.netBalanceSYP, 2772000);
      },
    );

    test(
      '\$100 USD income with \$50 exchanged at 15,000 leaves \$50 USD + 750,000 SYP in hand',
      () {
        final salary = TransactionEntity(
          id: 'usd-ex-1',
          type: TransactionType.income,
          amount: 100,
          currency: CurrencyCode.usd,
          category: TransactionCategory.salary,
          date: DateTime.utc(2026, 12, 6),
          conversions: [
            ConversionEntity(
              id: 'c1',
              usdAmount: 50,
              exchangeRate: 15000,
              sypAmount: 750000,
              date: DateTime.utc(2026, 12, 6),
            ),
          ],
        );

        expect(salary.convertedUSD, 50.0);
        expect(salary.convertedSYP, 750000);
        expect(salary.remainingUSD, 50.0);
        expect(salary.conversionPercentage, 50);

        // App global rate is 15,400 (different from the 15,000 exchange rate used)
        final summary = computeSummary(
          transactions: [salary],
          year: 2026,
          month: 12,
          currentRate: 15400,
        );

        // In hand: $50 USD + 750,000 SYP
        expect(summary.wallet.walletUSD, 50.0);
        expect(summary.wallet.walletSYP, 750000);
        expect(summary.wallet.remainingUnconvertedUSD, 50.0);
        expect(summary.usdIncomes.length, 1);

        // Live combined balance at app rate 15,400:
        // SYP: 750,000 + (50 * 15,400) = 1,520,000 SYP
        // USD: 50 + (750,000 / 15,400) = $98.70
        expect(summary.wallet.combinedBalanceInSyp(15400), 1520000);
        expect(summary.wallet.combinedBalanceInUsd(15400), 98.7);
        expect(summary.totalIncomeSYP, 1520000);
        expect(summary.totalIncomeUSD, 98.7);
      },
    );
  });

  group('ValidateTransactionUseCase', () {
    const validator = ValidateTransactionUseCase();

    test('requires title and strips category for expenses; strips title for incomes', () {
      final blankExpense = TransactionEntity(
        id: '',
        title: '   ',
        type: TransactionType.expense,
        amount: 25,
        currency: CurrencyCode.usd,
        date: DateTime.utc(2026, 12, 1),
      );
      expect(
        () => validator.validateAndNormalize(blankExpense),
        throwsA(isA<ValidationException>()),
      );

      final validExpense = TransactionEntity(
        id: '',
        title: '  Coffee  ',
        type: TransactionType.expense,
        amount: 4,
        currency: CurrencyCode.usd,
        category: TransactionCategory.other,
        date: DateTime.utc(2026, 12, 1),
      );
      final normalizedExpense = validator.validateAndNormalize(validExpense);
      expect(normalizedExpense.title, 'Coffee');
      expect(normalizedExpense.category, isNull);

      final sypIncome = TransactionEntity(
        id: '',
        title: 'Should be removed',
        type: TransactionType.income,
        amount: 150000,
        currency: CurrencyCode.syp,
        category: TransactionCategory.gift,
        date: DateTime.utc(2026, 12, 1),
      );
      final normalizedIncome = validator.validateAndNormalize(sypIncome);
      expect(normalizedIncome.title, isEmpty);
      expect(normalizedIncome.category, TransactionCategory.gift);
      expect(normalizedIncome.amount, 150000);
    });

    test('requires explicit exchange rate > 0 and enforces USD balance cap on conversions', () {
      final income = TransactionEntity(
        id: '1',
        type: TransactionType.income,
        amount: 100,
        currency: CurrencyCode.usd,
        category: TransactionCategory.salary,
        date: DateTime.utc(2026, 12, 1),
      );

      // Missing exchange rate (0) must fail validation
      expect(
        () => validator.validateNewConversion(
          income: income,
          conversion: ConversionEntity(
            id: '',
            usdAmount: 50,
            exchangeRate: 0,
            sypAmount: 0,
            date: DateTime.utc(2026, 12, 2),
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      // Exceeding USD income amount must fail validation
      expect(
        () => validator.validateNewConversion(
          income: income,
          conversion: ConversionEntity(
            id: '',
            usdAmount: 101,
            exchangeRate: 15000,
            sypAmount: 1515000,
            date: DateTime.utc(2026, 12, 2),
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      // Valid $50 @ 15,000 computes exact 750,000 SYP
      final valid = validator.validateNewConversion(
        income: income,
        conversion: ConversionEntity(
          id: '',
          usdAmount: 50,
          exchangeRate: 15000,
          sypAmount: 0,
          date: DateTime.utc(2026, 12, 2),
        ),
      );
      expect(valid.usdAmount, 50.0);
      expect(valid.exchangeRate, 15000.0);
      expect(valid.sypAmount, 750000);
    });
  });

  group('Comma Monetary Formatting & ThousandsSeparatorInputFormatter', () {
    test('AppFormatters formats and parses comma-separated values cleanly', () {
      expect(AppFormatters.formatWholeNumber(15000), '15,000');
      expect(AppFormatters.formatWholeNumber(150000), '150,000');
      expect(AppFormatters.formatWholeNumber(1000000), '1,000,000');
      expect(AppFormatters.formatSyp(150000, languageCode: 'en'), '150,000 SYP');
      expect(AppFormatters.formatSyp(1000000, languageCode: 'ar'), '1,000,000 ل.س');
      expect(AppFormatters.formatUsd(15000), r'$15,000.00');
      expect(AppFormatters.formatInputNumber(150000, allowDecimal: false), '150,000');
      expect(AppFormatters.formatInputNumber(1500.5, allowDecimal: true), '1,500.5');
      expect(AppFormatters.formatInputNumber(1500.0, allowDecimal: true), '1,500');
      expect(AppFormatters.parseFormattedNumber('1,000,000'), 1000000);
      expect(AppFormatters.parseFormattedNumber('150,000'), 150000);
      expect(AppFormatters.parseFormattedNumber('١٥٠,٠٠٠'), 150000);
    });

    test('ThousandsSeparatorInputFormatter inserts commas live and handles comma backspace', () {
      const intFmt = ThousandsSeparatorInputFormatter(allowDecimal: false);
      const decFmt = ThousandsSeparatorInputFormatter(allowDecimal: true);

      TextEditingValue apply(
        ThousandsSeparatorInputFormatter fmt,
        String oldText,
        String newText, {
        int? oldCursor,
        int? newCursor,
      }) {
        return fmt.formatEditUpdate(
          TextEditingValue(
            text: oldText,
            selection: TextSelection.collapsed(
              offset: oldCursor ?? oldText.length,
            ),
          ),
          TextEditingValue(
            text: newText,
            selection: TextSelection.collapsed(
              offset: newCursor ?? newText.length,
            ),
          ),
        );
      }

      expect(apply(intFmt, '', '15000').text, '15,000');
      expect(apply(intFmt, '', '150000').text, '150,000');
      expect(apply(intFmt, '', '1000000').text, '1,000,000');
      expect(apply(intFmt, '', '١٥٠٠٠٠').text, '150,000');

      final afterCommaBackspace = apply(
        intFmt,
        '15,000',
        '15000',
        oldCursor: 3,
        newCursor: 2,
      );
      expect(afterCommaBackspace.text, '1,000');
      expect(afterCommaBackspace.selection.baseOffset, 1);

      expect(apply(decFmt, '', '1500.').text, '1,500.');
      expect(apply(decFmt, '', '1500.559').text, '1,500.55');
      expect(apply(decFmt, '', '.5').text, '0.5');
    });
  });

  group('BalancePeriodScope (Month / Year / All Time)', () {
    test('aggregates Month, Year, and All Time Net Balance, Wallets, and Trends accurately', () {
      const computeSummary = ComputeMonthlySummaryUseCase();
      final txs = <TransactionEntity>[
        // 2025 transaction
        TransactionEntity(
          id: 'tx-2025-inc',
          type: TransactionType.income,
          title: '',
          amount: 500,
          currency: CurrencyCode.usd,
          category: TransactionCategory.salary,
          date: DateTime.utc(2025, 11, 10),
        ),
        // 2026 Jan USD income with partial conversion ($100 -> 1,500,000 SYP)
        TransactionEntity(
          id: 'tx-2026-jan-inc',
          type: TransactionType.income,
          title: '',
          amount: 400,
          currency: CurrencyCode.usd,
          category: TransactionCategory.salary,
          date: DateTime.utc(2026, 1, 5),
          conversions: [
            ConversionEntity(
              id: 'conv-1',
              usdAmount: 100,
              exchangeRate: 15000,
              sypAmount: 1500000,
              date: DateTime.utc(2026, 1, 6),
            ),
          ],
        ),
        // 2026 Dec USD expense ($50) & SYP expense (300,000 SYP)
        TransactionEntity(
          id: 'tx-2026-dec-exp-usd',
          type: TransactionType.expense,
          title: 'Rent',
          amount: 50,
          currency: CurrencyCode.usd,
          date: DateTime.utc(2026, 12, 3),
        ),
        TransactionEntity(
          id: 'tx-2026-dec-exp-syp',
          type: TransactionType.expense,
          title: 'Groceries',
          amount: 300000,
          currency: CurrencyCode.syp,
          date: DateTime.utc(2026, 12, 4),
        ),
      ];

      // 1. Month scope (Dec 2026): only the 2 Dec expenses
      final monthSummary = computeSummary(
        transactions: txs,
        year: 2026,
        month: 12,
        scope: BalancePeriodScope.month,
        currentRate: 15000,
      );
      expect(monthSummary.scope, BalancePeriodScope.month);
      expect(monthSummary.totalTransactions, 2);
      expect(monthSummary.wallet.walletUSD, -50.0);
      expect(monthSummary.wallet.walletSYP, -300000);
      expect(monthSummary.monthlyTrend.length, 6);

      // 2. Year scope (2026): Jan income ($400, $100 converted -> 1.5M SYP) + Dec expenses
      final yearSummary = computeSummary(
        transactions: txs,
        year: 2026,
        month: 12,
        scope: BalancePeriodScope.year,
        currentRate: 15000,
      );
      expect(yearSummary.scope, BalancePeriodScope.year);
      expect(yearSummary.totalTransactions, 3);
      // walletUSD = 400 - 100 - 50 = 250; walletSYP = 0 + 1,500,000 - 300,000 = 1,200,000
      expect(yearSummary.wallet.walletUSD, 250.0);
      expect(yearSummary.wallet.walletSYP, 1200000);
      expect(yearSummary.monthlyTrend.length, 12);
      expect(yearSummary.monthlyTrend.first.month, 1);
      expect(yearSummary.monthlyTrend.last.month, 12);

      // 3. All Time scope: includes 2025 ($500 USD) + all of 2026
      final allTimeSummary = computeSummary(
        transactions: txs,
        year: 2026,
        month: 12,
        scope: BalancePeriodScope.allTime,
        currentRate: 15000,
      );
      expect(allTimeSummary.scope, BalancePeriodScope.allTime);
      expect(allTimeSummary.totalTransactions, 4);
      // walletUSD = (500 + 400) - 100 - 50 = 750; walletSYP = 1,200,000
      expect(allTimeSummary.wallet.walletUSD, 750.0);
      expect(allTimeSummary.wallet.walletSYP, 1200000);
      expect(allTimeSummary.monthlyTrend.length, 12);
      expect(allTimeSummary.monthlyTrend.last.year, 2026);
      expect(allTimeSummary.monthlyTrend.last.month, 12);
    });
  });
}
