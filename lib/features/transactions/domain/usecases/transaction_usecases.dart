import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/validate_transaction_usecase.dart';

class WatchTransactionsUseCase {
  const WatchTransactionsUseCase(this._repository);
  final TransactionRepository _repository;

  Stream<List<TransactionEntity>> call() => _repository.watchTransactions();
}

class WatchTransactionsInRangeUseCase {
  const WatchTransactionsInRangeUseCase(this._repository);
  final TransactionRepository _repository;

  Stream<List<TransactionEntity>> call({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) {
    return _repository.watchTransactionsInRange(
      startInclusive: startInclusive,
      endExclusive: endExclusive,
    );
  }
}

class CreateTransactionUseCase {
  const CreateTransactionUseCase(
    this._repository,
    this._validator, {
    this.currentRate,
  });

  final TransactionRepository _repository;
  final ValidateTransactionUseCase _validator;
  final double Function()? currentRate;

  Future<TransactionEntity> call(TransactionEntity transaction) async {
    final normalized = _validator.validateAndNormalize(transaction);
    final existing = await _repository.getTransactions();
    _validator.validateBalanceInvariant(
      existingTransactions: existing,
      candidate: normalized,
      currentRate: currentRate?.call() ?? AppConstants.defaultExchangeRate,
    );
    return _repository.createTransaction(normalized);
  }
}

class UpdateTransactionUseCase {
  const UpdateTransactionUseCase(
    this._repository,
    this._validator, {
    this.currentRate,
  });

  final TransactionRepository _repository;
  final ValidateTransactionUseCase _validator;
  final double Function()? currentRate;

  Future<TransactionEntity> call(TransactionEntity transaction) async {
    final existing = await _repository.getTransactions();
    TransactionEntity? current;
    for (final tx in existing) {
      if (tx.id == transaction.id) {
        current = tx;
        break;
      }
    }

    // Preserve existing USD -> SYP conversions when validating edits so we
    // also enforce conversion caps & exact USD value on edit.
    final isUsdIncome = transaction.type == TransactionType.income &&
        transaction.currency == CurrencyCode.usd;
    final candidateWithConvs = transaction.conversions.isEmpty &&
            isUsdIncome &&
            current != null &&
            current.conversions.isNotEmpty
        ? transaction.copyWith(conversions: current.conversions)
        : transaction;

    final normalized = _validator.validateAndNormalize(candidateWithConvs);
    _validator.validateBalanceInvariant(
      existingTransactions: existing,
      candidate: normalized,
      excludingTransactionId: normalized.id,
      currentRate: currentRate?.call() ?? AppConstants.defaultExchangeRate,
    );
    return _repository.updateTransaction(normalized);
  }
}

class DeleteTransactionUseCase {
  const DeleteTransactionUseCase(
    this._repository, {
    this.validator = const ValidateTransactionUseCase(),
    this.currentRate,
  });

  final TransactionRepository _repository;
  final ValidateTransactionUseCase validator;
  final double Function()? currentRate;

  Future<void> call(String id) async {
    final existing = await _repository.getTransactions();
    validator.validateBalanceInvariant(
      existingTransactions: existing,
      excludingTransactionId: id,
      currentRate: currentRate?.call() ?? AppConstants.defaultExchangeRate,
    );
    return _repository.deleteTransaction(id);
  }
}

class AddIncomeConversionUseCase {
  const AddIncomeConversionUseCase(this._repository, this._validator);
  final TransactionRepository _repository;
  final ValidateTransactionUseCase _validator;

  Future<TransactionEntity> call({
    required TransactionEntity income,
    required ConversionEntity conversion,
  }) {
    final normalized = _validator.validateNewConversion(
      income: income,
      conversion: conversion,
    );
    return _repository.addIncomeConversion(
      transactionId: income.id,
      conversion: normalized,
    );
  }
}

class DeleteIncomeConversionUseCase {
  const DeleteIncomeConversionUseCase(this._repository);
  final TransactionRepository _repository;

  Future<TransactionEntity> call({
    required String transactionId,
    required String conversionId,
  }) {
    return _repository.deleteIncomeConversion(
      transactionId: transactionId,
      conversionId: conversionId,
    );
  }
}
