import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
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
  const CreateTransactionUseCase(this._repository, this._validator);
  final TransactionRepository _repository;
  final ValidateTransactionUseCase _validator;

  Future<TransactionEntity> call(TransactionEntity transaction) {
    final normalized = _validator.validateAndNormalize(transaction);
    return _repository.createTransaction(normalized);
  }
}

class UpdateTransactionUseCase {
  const UpdateTransactionUseCase(this._repository, this._validator);
  final TransactionRepository _repository;
  final ValidateTransactionUseCase _validator;

  Future<TransactionEntity> call(TransactionEntity transaction) {
    final normalized = _validator.validateAndNormalize(transaction);
    return _repository.updateTransaction(normalized);
  }
}

class DeleteTransactionUseCase {
  const DeleteTransactionUseCase(this._repository);
  final TransactionRepository _repository;

  Future<void> call(String id) => _repository.deleteTransaction(id);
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
