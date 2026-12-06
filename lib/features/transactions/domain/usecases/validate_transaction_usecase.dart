import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';

/// Pure domain validator enforcing all ExpenseTracker business invariants.
class ValidateTransactionUseCase {
  const ValidateTransactionUseCase();

  /// Validates a transaction and returns a normalized copy stored strictly in its
  /// native currency (fixed SYP integer for SYP, 2-decimal USD for USD), along with
  /// any validated USD -> SYP cash conversions on USD income entries.
  TransactionEntity validateAndNormalize(TransactionEntity input) {
    final isExpense = input.type == TransactionType.expense;
    final trimmedTitle = isExpense ? input.title.trim() : '';
    final trimmedNotes = input.notes.trim();
    final errors = <String, String>{};

    final normalizedAmount = input.currency == CurrencyCode.syp
        ? input.amount.roundToDouble()
        : CurrencyCalculator.round2(input.amount);

    if (isExpense && trimmedTitle.isEmpty) {
      errors['title'] = 'Title is required';
    }
    if (input.amount <= 0 || normalizedAmount <= 0) {
      errors['amount'] = 'Amount must be greater than 0';
    }
    if (trimmedNotes.length > AppConstants.maxTransactionNotesLength) {
      errors['notes'] =
          'Notes cannot exceed ${AppConstants.maxTransactionNotesLength} characters';
    }

    if (errors.isNotEmpty) {
      throw ValidationException(errors.values.first, fieldErrors: errors);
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
