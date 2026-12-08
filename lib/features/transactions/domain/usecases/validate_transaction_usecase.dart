import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Pure domain snapshot of total recorded incomes, expenses, and spendable balance
/// evaluated at a specific [exchangeRate].
class AvailableBalanceSnapshot {
  const AvailableBalanceSnapshot({
    required this.totalIncomeUsd,
    required this.totalIncomeSyp,
    required this.totalSpentUsd,
    required this.totalSpentSyp,
    required this.netUsd,
    required this.netSyp,
    required this.maxSpendableUsd,
    required this.maxSpendableSyp,
    required this.incomeCount,
    required this.exchangeRate,
  });

  final double totalIncomeUsd;
  final double totalIncomeSyp;
  final double totalSpentUsd;
  final double totalSpentSyp;
  final double netUsd;
  final double netSyp;

  /// Largest USD expense allowed without making net balance negative (floored to cents).
  final double maxSpendableUsd;

  /// Largest canonical Old SYP expense allowed without making net balance negative.
  final int maxSpendableSyp;
  final int incomeCount;
  final double exchangeRate;

  bool get hasIncome => incomeCount > 0 && totalIncomeSyp > 0.5;
  bool get hasAvailableBalance => maxSpendableUsd >= 0.01 || maxSpendableSyp >= 1;
}

/// Pure domain validator enforcing all ExpenseTracker business invariants.
class ValidateTransactionUseCase {
  const ValidateTransactionUseCase();

  static const double _usdBalanceTolerance = AppConstants.conversionTolerance;
  static const double _sypBalanceTolerance = 0.5;

  /// Computes total recorded incomes, expenses, and remaining spendable balance
  /// at [currentRate], optionally excluding [excludingTransactionId] (used when editing).
  AvailableBalanceSnapshot computeAvailableBalance({
    required Iterable<TransactionEntity> transactions,
    required double currentRate,
    String? excludingTransactionId,
  }) {
    final rate =
        currentRate > 0 ? currentRate : AppConstants.defaultExchangeRate;
    final excludeId = excludingTransactionId?.trim();

    double incomeUsd = 0;
    double incomeSyp = 0;
    double spentUsd = 0;
    double spentSyp = 0;
    int incomeCount = 0;

    for (final tx in transactions) {
      if (excludeId != null && excludeId.isNotEmpty && tx.id == excludeId) {
        continue;
      }
      if (tx.isIncome) {
        incomeUsd += tx.exactUsd(rate);
        incomeSyp += tx.exactSyp(rate);
        incomeCount++;
      } else {
        spentUsd += tx.exactUsd(rate);
        spentSyp += tx.exactSyp(rate);
      }
    }

    final netUsd = incomeUsd - spentUsd;
    final netSyp = incomeSyp - spentSyp;

    final maxUsd = netUsd <= 0
        ? 0.0
        : (((netUsd * 100.0) + 1e-6).floor() / 100.0);
    final maxSyp = netSyp <= 0 ? 0 : (netSyp + 1e-6).floor();

    return AvailableBalanceSnapshot(
      totalIncomeUsd: CurrencyCalculator.round2(incomeUsd),
      totalIncomeSyp: incomeSyp,
      totalSpentUsd: CurrencyCalculator.round2(spentUsd),
      totalSpentSyp: spentSyp,
      netUsd: netUsd,
      netSyp: netSyp,
      maxSpendableUsd: maxUsd,
      maxSpendableSyp: maxSyp,
      incomeCount: incomeCount,
      exchangeRate: rate,
    );
  }

  /// Validates that adding, updating, or deleting a transaction never leaves total
  /// expenses exceeding total income (no negative net balance).
  void validateBalanceInvariant({
    required List<TransactionEntity> existingTransactions,
    TransactionEntity? candidate,
    String? excludingTransactionId,
    required double currentRate,
  }) {
    final before = computeAvailableBalance(
      transactions: existingTransactions,
      currentRate: currentRate,
    );
    final withoutTarget = computeAvailableBalance(
      transactions: existingTransactions,
      currentRate: currentRate,
      excludingTransactionId: excludingTransactionId,
    );

    if (candidate == null) {
      // Deletion check: deleting an income must not push balance below zero.
      TransactionEntity? target;
      for (final tx in existingTransactions) {
        if (tx.id == excludingTransactionId) {
          target = tx;
          break;
        }
      }
      if (target == null || !target.isIncome) return;

      final deficitAfterDelete =
          withoutTarget.netUsd < -_usdBalanceTolerance ||
              withoutTarget.netSyp < -_sypBalanceTolerance;
      final worsensBalance =
          withoutTarget.netUsd < before.netUsd - 1e-6 ||
              withoutTarget.netSyp < before.netSyp - 0.1;

      if (deficitAfterDelete && worsensBalance) {
        throw ValidationException(
          'Cannot delete this income because recorded expenses exceed remaining income.',
          code: TransactionValidationCode.incomeDeleteWithExpenses,
          availableUsd: before.maxSpendableUsd,
          availableSyp: before.maxSpendableSyp,
        );
      }
      return;
    }

    final after = computeAvailableBalance(
      transactions: [
        for (final tx in existingTransactions)
          if (tx.id != excludingTransactionId) tx,
        candidate,
      ],
      currentRate: currentRate,
    );

    final isDeficit =
        after.netUsd < -_usdBalanceTolerance ||
            after.netSyp < -_sypBalanceTolerance;
    if (!isDeficit) return;

    if (candidate.isExpense) {
      if (!withoutTarget.hasIncome) {
        throw const ValidationException(
          'You cannot add an expense without recorded income.',
          code: TransactionValidationCode.noIncomeAvailable,
          availableUsd: 0,
          availableSyp: 0,
        );
      }

      // If legacy data was already negative BEFORE this edit and editing an
      // existing expense strictly reduces the deficit, allow cleanup.
      final isEdit =
          excludingTransactionId != null && excludingTransactionId.isNotEmpty;
      final improvesLegacyDeficit = isEdit &&
          (before.netUsd < -_usdBalanceTolerance ||
              before.netSyp < -_sypBalanceTolerance) &&
          after.netUsd >= before.netUsd - 1e-6 &&
          after.netSyp >= before.netSyp - 0.1;
      if (improvesLegacyDeficit) return;

      throw ValidationException(
        'Expense exceeds your available balance. '
        'Maximum allowed is ${AppFormatters.formatUsd(withoutTarget.maxSpendableUsd)} '
        '(${AppFormatters.formatSyp(withoutTarget.maxSpendableSyp, languageCode: 'en')}).',
        code: TransactionValidationCode.expenseExceedsBalance,
        availableUsd: withoutTarget.maxSpendableUsd,
        availableSyp: withoutTarget.maxSpendableSyp,
      );
    }

    // Editing an income downward below existing expenses must also be blocked.
    final lowersBalance =
        after.netUsd < before.netUsd - 1e-6 ||
            after.netSyp < before.netSyp - 0.1;
    if (lowersBalance) {
      throw ValidationException(
        'Cannot reduce income below existing expenses.',
        code: TransactionValidationCode.incomeEditBelowExpenses,
        availableUsd: withoutTarget.maxSpendableUsd,
        availableSyp: withoutTarget.maxSpendableSyp,
      );
    }
  }

  /// Validates a transaction and returns a normalized copy stored strictly in its
  /// native currency (fixed SYP integer for SYP, 2-decimal USD for USD), along with
  /// any validated USD -> SYP cash conversions on USD income entries.
  TransactionEntity validateAndNormalize(TransactionEntity input) {
    final isExpense = input.type == TransactionType.expense;
    final trimmedTitle = isExpense ? input.title.trim() : '';
    final trimmedNotes = input.notes.trim();
    final errors = <String, String>{};
    var primaryCode = TransactionValidationCode.generic;

    final normalizedAmount = input.currency == CurrencyCode.syp
        ? input.amount.roundToDouble()
        : CurrencyCalculator.round2(input.amount);

    if (isExpense && trimmedTitle.isEmpty) {
      errors['title'] = 'Title is required';
      primaryCode = TransactionValidationCode.titleRequired;
    }
    if (input.amount <= 0 || normalizedAmount <= 0) {
      errors['amount'] = 'Amount must be greater than 0';
      if (primaryCode == TransactionValidationCode.generic) {
        primaryCode = TransactionValidationCode.amountMustBePositive;
      }
    }
    if (trimmedNotes.length > AppConstants.maxTransactionNotesLength) {
      errors['notes'] =
          'Notes cannot exceed ${AppConstants.maxTransactionNotesLength} characters';
      if (primaryCode == TransactionValidationCode.generic) {
        primaryCode = TransactionValidationCode.notesTooLong;
      }
    }

    if (errors.isNotEmpty) {
      throw ValidationException(
        errors.values.first,
        fieldErrors: errors,
        code: primaryCode,
      );
    }

    final normalizedConversions = <ConversionEntity>[];
    if (input.conversions.isNotEmpty) {
      if (input.type != TransactionType.income ||
          input.currency != CurrencyCode.usd) {
        throw const ValidationException(
          'Currency conversions only apply to USD income',
        );
      }

      double totalConverted = 0;
      for (final c in input.conversions) {
        validateConversionInput(
          usdAmount: c.usdAmount,
          exchangeRate: c.exchangeRate,
          notes: c.notes,
        );
        totalConverted += c.usdAmount;
        normalizedConversions.add(
          c.copyWith(
            usdAmount: CurrencyCalculator.round2(c.usdAmount),
            sypAmount: CurrencyCalculator.calculateConvertedSyp(
              usdAmount: c.usdAmount,
              exchangeRate: c.exchangeRate,
            ),
            notes: c.notes.trim(),
          ),
        );
      }

      if (totalConverted >
          normalizedAmount + AppConstants.conversionTolerance) {
        throw const ValidationException(
          'Converted USD amount cannot exceed total income amount',
          code: TransactionValidationCode.conversionExceedsIncome,
        );
      }
    }

    return input.copyWith(
      title: trimmedTitle,
      amount: normalizedAmount,
      category: () =>
          isExpense ? null : (input.category ?? TransactionCategory.other),
      notes: trimmedNotes,
      conversions: normalizedConversions,
    );
  }

  /// Validates an individual USD -> SYP cash exchange entry against [income].
  ConversionEntity validateNewConversion({
    required TransactionEntity income,
    required ConversionEntity conversion,
  }) {
    if (!income.isUsdIncome) {
      throw const ValidationException(
        'Only USD income transactions can be converted to SYP',
      );
    }

    validateConversionInput(
      usdAmount: conversion.usdAmount,
      exchangeRate: conversion.exchangeRate,
      notes: conversion.notes,
    );

    final alreadyConverted = income.convertedUSD;
    if (alreadyConverted + conversion.usdAmount >
        income.amount + AppConstants.conversionTolerance) {
      final remaining = income.remainingUSD;
      throw ValidationException(
        'Cannot convert ${AppFormatters.formatUsd(conversion.usdAmount)}. '
        'Remaining unconverted balance is ${AppFormatters.formatUsd(remaining)}',
      );
    }

    return conversion.copyWith(
      usdAmount: CurrencyCalculator.round2(conversion.usdAmount),
      sypAmount: CurrencyCalculator.calculateConvertedSyp(
        usdAmount: conversion.usdAmount,
        exchangeRate: conversion.exchangeRate,
      ),
      notes: conversion.notes.trim(),
    );
  }

  void validateConversionInput({
    required double usdAmount,
    required double exchangeRate,
    required String notes,
  }) {
    if (usdAmount < 0.01) {
      throw const ValidationException(
        'Please enter the exchanged USD amount (greater than 0)',
      );
    }
    if (exchangeRate <= 0) {
      throw const ValidationException(
        'Please enter the exchange rate used (1\$ = SYP)',
      );
    }
    if (notes.trim().length > AppConstants.maxConversionNotesLength) {
      throw const ValidationException(
        'Notes cannot exceed ${AppConstants.maxConversionNotesLength} characters',
      );
    }
  }
}
