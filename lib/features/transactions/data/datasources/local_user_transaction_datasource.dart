import 'dart:async';
import 'dart:convert';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/features/transactions/data/datasources/transaction_remote_datasource.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Per-user persistent local data source backed by [SharedPreferences].
///
/// Used automatically on platforms without cloud credentials (e.g., Windows
/// desktop previews or `--dart-define=USE_LOCAL_MEMORY=true`), while preserving
/// strict per-user data isolation across accounts and restarts.
class LocalUserTransactionDataSource implements TransactionRemoteDataSource {
  LocalUserTransactionDataSource({
    required this.prefs,
    required this.currentUserId,
    this.uuid = const Uuid(),
  });

  final SharedPreferences prefs;
  final String Function() currentUserId;
  final Uuid uuid;

  final StreamController<String> _changeBus =
      StreamController<String>.broadcast();

  String _storageKey(String uid) =>
      '${AppConstants.prefLocalTransactionsPrefix}$uid';

  List<TransactionEntity> _readForUser(String uid) {
    if (uid.isEmpty) return const [];
    final raw = prefs.getString(_storageKey(uid));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final list = decoded
          .map((item) => _fromJson(Map<String, dynamic>.from(item as Map)))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeForUser(String uid, List<TransactionEntity> items) async {
    if (uid.isEmpty) return;
    final sorted = List<TransactionEntity>.of(items)
      ..sort((a, b) => b.date.compareTo(a.date));
    final encoded = jsonEncode(sorted.map(_toJson).toList());
    await prefs.setString(_storageKey(uid), encoded);
    _changeBus.add(uid);
  }

  String _requireUid() {
    final uid = currentUserId().trim();
    if (uid.isEmpty) {
      throw const ValidationException('Sign in required to access data');
    }
    return uid;
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() async* {
    final uid = currentUserId().trim();
    if (uid.isEmpty) {
      yield const [];
      return;
    }
    yield _readForUser(uid);
    await for (final changedUid in _changeBus.stream) {
      if (changedUid == uid) {
        yield _readForUser(uid);
      }
    }
  }

  @override
  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) {
    final startUtc = startInclusive.toUtc();
    final endUtc = endExclusive.toUtc();
    return watchTransactions().map(
      (list) => list
          .where(
            (tx) =>
                !tx.date.toUtc().isBefore(startUtc) &&
                tx.date.toUtc().isBefore(endUtc),
          )
          .toList(),
    );
  }

  @override
  Future<TransactionEntity> createTransaction(
    TransactionEntity transaction,
  ) async {
    final uid = _requireUid();
    final items = _readForUser(uid);
    final now = DateTime.now().toUtc();
    final created = transaction.copyWith(
      id: transaction.id.isEmpty ? uuid.v4() : transaction.id,
      conversions: transaction.conversions
          .map((c) => c.id.isEmpty ? c.copyWith(id: uuid.v4()) : c)
          .toList(),
      createdAt: now,
      updatedAt: now,
    );
    items.add(created);
    await _writeForUser(uid, items);
    return created;
  }

  @override
  Future<TransactionEntity> updateTransaction(
    TransactionEntity transaction,
  ) async {
    final uid = _requireUid();
    final items = _readForUser(uid);
    final idx = items.indexWhere((e) => e.id == transaction.id);
    if (idx == -1) {
      throw const NotFoundException('Transaction not found');
    }
    final updated = transaction.copyWith(
      conversions: items[idx].conversions,
      createdAt: items[idx].createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    items[idx] = updated;
    await _writeForUser(uid, items);
    return updated;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final uid = _requireUid();
    final items = _readForUser(uid)..removeWhere((e) => e.id == id);
    await _writeForUser(uid, items);
  }

  @override
  Future<TransactionEntity> addIncomeConversion({
    required String transactionId,
    required ConversionEntity conversion,
  }) async {
    final uid = _requireUid();
    final items = _readForUser(uid);
    final idx = items.indexWhere((e) => e.id == transactionId);
    if (idx == -1) {
      throw const NotFoundException('Transaction not found');
    }
    final income = items[idx];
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
    items[idx] = updated;
    await _writeForUser(uid, items);
    return updated;
  }

  @override
  Future<TransactionEntity> deleteIncomeConversion({
    required String transactionId,
    required String conversionId,
  }) async {
    final uid = _requireUid();
    final items = _readForUser(uid);
    final idx = items.indexWhere((e) => e.id == transactionId);
    if (idx == -1) {
      throw const NotFoundException('Transaction not found');
    }
    final income = items[idx];
    final updated = income.copyWith(
      conversions:
          income.conversions.where((c) => c.id != conversionId).toList(),
      updatedAt: DateTime.now().toUtc(),
    );
    items[idx] = updated;
    await _writeForUser(uid, items);
    return updated;
  }

  static Map<String, dynamic> _toJson(TransactionEntity tx) => {
        'id': tx.id,
        if (tx.isExpense) 'title': tx.title,
        'type': tx.type.value,
        'amount': tx.amount,
        'currency': tx.currency.value,
        'exchangeRate': tx.exchangeRate,
        'amountUSD': tx.amountUSD,
        'amountSYP': tx.amountSYP,
        'category': tx.category.value,
        'date': tx.date.toUtc().toIso8601String(),
        'notes': tx.notes,
        'createdAt': tx.createdAt?.toUtc().toIso8601String(),
        'updatedAt': tx.updatedAt?.toUtc().toIso8601String(),
        'conversions': tx.conversions
            .map(
              (c) => {
                'id': c.id,
                'usdAmount': c.usdAmount,
                'exchangeRate': c.exchangeRate,
                'sypAmount': c.sypAmount,
                'date': c.date.toUtc().toIso8601String(),
                'notes': c.notes,
              },
            )
            .toList(),
      };

  static TransactionEntity _fromJson(Map<String, dynamic> map) {
    final rawConversions = (map['conversions'] as List<dynamic>?) ?? const [];
    return TransactionEntity(
      id: (map['id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      type: TransactionType.fromValue(map['type'] as String?),
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      currency: CurrencyCode.fromValue(map['currency'] as String?),
      exchangeRate: (map['exchangeRate'] as num?)?.toDouble() ??
          AppConstants.defaultExchangeRate,
      amountUSD: (map['amountUSD'] as num?)?.toDouble() ?? 0,
      amountSYP: (map['amountSYP'] as num?)?.toDouble() ?? 0,
      category: TransactionCategory.fromValue(map['category'] as String?),
      date: DateTime.tryParse((map['date'] as String?) ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      notes: (map['notes'] as String?) ?? '',
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '')?.toUtc(),
      updatedAt: DateTime.tryParse((map['updatedAt'] as String?) ?? '')?.toUtc(),
      conversions: rawConversions.map((item) {
        final c = Map<String, dynamic>.from(item as Map);
        return ConversionEntity(
          id: (c['id'] as String?) ?? '',
          usdAmount: (c['usdAmount'] as num?)?.toDouble() ?? 0,
          exchangeRate: (c['exchangeRate'] as num?)?.toDouble() ??
              AppConstants.defaultExchangeRate,
          sypAmount: (c['sypAmount'] as num?)?.toInt() ?? 0,
          date: DateTime.tryParse((c['date'] as String?) ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
          notes: (c['notes'] as String?) ?? '',
        );
      }).toList(),
    );
  }
}
