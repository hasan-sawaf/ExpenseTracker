import 'dart:async';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/features/transactions/data/datasources/transaction_remote_datasource.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:uuid/uuid.dart';

/// Temporary local in-memory data source so the Flutter app runs immediately
/// before Firebase is configured in the next step.
///
/// Swap this for [FirestoreTransactionDataSource] in `injection_container.dart`
/// once `firebase_options.dart` is generated via the Firebase plugin.
class InMemoryTransactionDataSource implements TransactionRemoteDataSource {
  InMemoryTransactionDataSource({this.uuid = const Uuid()});

  final Uuid uuid;
  final List<TransactionEntity> _items = [];
  final StreamController<List<TransactionEntity>> _controller =
      StreamController<List<TransactionEntity>>.broadcast();

  void _emit() {
    final sorted = List<TransactionEntity>.of(_items)
      ..sort((a, b) => b.date.compareTo(a.date));
    _controller.add(sorted);
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() async* {
    yield List<TransactionEntity>.of(_items)
      ..sort((a, b) => b.date.compareTo(a.date));
    yield* _controller.stream;
  }

  @override
  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) {
    return watchTransactions().map(
      (list) => list
          .where(
            (tx) =>
                !tx.date.toUtc().isBefore(startInclusive.toUtc()) &&
                tx.date.toUtc().isBefore(endExclusive.toUtc()),
          )
          .toList(),
    );
  }

  @override
  Future<TransactionEntity> createTransaction(
    TransactionEntity transaction,
  ) async {
    final now = DateTime.now().toUtc();
    final created = transaction.copyWith(
      id: transaction.id.isEmpty ? uuid.v4() : transaction.id,
      conversions: transaction.conversions
          .map((c) => c.id.isEmpty ? c.copyWith(id: uuid.v4()) : c)
          .toList(),
      createdAt: now,
      updatedAt: now,
    );
    _items.add(created);
    _emit();
    return created;
  }

  @override
  Future<TransactionEntity> updateTransaction(
    TransactionEntity transaction,
  ) async {
    final idx = _items.indexWhere((e) => e.id == transaction.id);
    if (idx == -1) {
      throw const NotFoundException('Transaction not found');
    }
    final updated = transaction.copyWith(
      conversions: _items[idx].conversions,
      createdAt: _items[idx].createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    _items[idx] = updated;
    _emit();
    return updated;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _items.removeWhere((e) => e.id == id);
    _emit();
  }

  @override
  Future<TransactionEntity> addIncomeConversion({
    required String transactionId,
    required ConversionEntity conversion,
  }) async {
    final idx = _items.indexWhere((e) => e.id == transactionId);
    if (idx == -1) {
      throw const NotFoundException('Transaction not found');
    }
    final income = _items[idx];
    if (income.convertedUSD + conversion.usdAmount >
        income.amount + AppConstants.conversionTolerance) {
      throw ValidationException(
        'Cannot convert \$${conversion.usdAmount}. '
        'Remaining unconverted balance is \$${income.remainingUSD}',
      );
    }
    final entry = conversion.id.isEmpty
        ? conversion.copyWith(id: uuid.v4())
        : conversion;
    final updated = income.copyWith(
      conversions: [...income.conversions, entry],
      updatedAt: DateTime.now().toUtc(),
    );
    _items[idx] = updated;
    _emit();
    return updated;
  }

  @override
  Future<TransactionEntity> deleteIncomeConversion({
    required String transactionId,
    required String conversionId,
  }) async {
    final idx = _items.indexWhere((e) => e.id == transactionId);
    if (idx == -1) {
      throw const NotFoundException('Transaction not found');
    }
    final income = _items[idx];
    final updated = income.copyWith(
      conversions:
          income.conversions.where((c) => c.id != conversionId).toList(),
      updatedAt: DateTime.now().toUtc(),
    );
    _items[idx] = updated;
    _emit();
    return updated;
  }
}
