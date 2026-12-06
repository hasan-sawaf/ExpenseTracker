import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/transactions/data/datasources/transaction_remote_datasource.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

/// Cloud Firestore implementation of [TransactionRemoteDataSource].
///
/// Stores every user's financial data privately under `users/{uid}/transactions/{txId}`:
/// - **Expenses**: store required `title`, omit `category`.
/// - **Incomes**: store required `category` (`salary`, `gift`, `other`), omit `title`.
/// - **Amounts**: stored strictly in native `amount` + `currency` (`USD` or `SYP`) —
///   zero per-transaction `exchangeRate`, `amountUSD`, or `amountSYP`.
/// - **USD Income Conversions**: stored inside `conversions` only for USD income entries.
class FirestoreTransactionDataSource implements TransactionRemoteDataSource {
  FirestoreTransactionDataSource({
    required this.currentUserId,
    FirebaseFirestore? firestore,
    this.uuid = const Uuid(),
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String Function() currentUserId;
  final FirebaseFirestore _firestore;
  final Uuid uuid;
  final Set<String> _sanitizedUsers = <String>{};

  String _requireUid() {
    final uid = currentUserId().trim();
    if (uid.isEmpty) {
      throw const ValidationException('Sign in required to access your data.');
    }
    return uid;
  }

  FirestoreDataException _mapDataError(Object error, String fallbackMessage) {
    if (error is FirebaseException) {
      debugPrint('Cloud storage error [${error.code}]: ${error.message}');
      switch (error.code) {
        case 'unauthenticated':
          return const FirestoreDataException(
            'Your session expired. Please sign in again.',
          );
        case 'unavailable':
        case 'deadline-exceeded':
          return const FirestoreDataException(
            'No internet connection. Please try again when online.',
          );
        case 'permission-denied':
          return const FirestoreDataException(
            'Permission denied while saving data. Please check your account and try again.',
          );
      }
    } else {
      debugPrint('Unexpected storage error: $error');
    }
    return FirestoreDataException(fallbackMessage);
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _txCollection(String uid) =>
      _userDoc(uid).collection('transactions');

  /// Creates or merges the authenticated user's profile and active rate preference,
  /// while cleaning up any legacy `displayCurrency` field.
  Future<void> upsertUserProfile({
    String? displayName,
    String? email,
    double? defaultDailyRate,
    bool isInitialCreate = false,
  }) async {
    final uid = currentUserId().trim();
    if (uid.isEmpty) return;
    try {
      final data = <String, dynamic>{
        'displayCurrency': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (isInitialCreate) {
        data['createdAt'] = FieldValue.serverTimestamp();
      }
      if (displayName != null) {
        data['displayName'] = displayName.trim();
      }
      if (email != null && email.trim().isNotEmpty) {
        data['email'] = email.trim();
      }
      if (defaultDailyRate != null && defaultDailyRate > 0) {
        data['defaultDailyRate'] = defaultDailyRate;
      }
      await _userDoc(uid).set(data, SetOptions(merge: true));
    } catch (_) {
      // Non-fatal preference sync failure; local settings remain authoritative offline.
    }
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() {
    final uid = currentUserId().trim();
    if (uid.isEmpty) return Stream.value(const []);

    return _txCollection(uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) {
      unawaited(_maybeSanitizeLegacyDocs(uid, snap));
      return snap.docs.map(_fromDoc).toList();
    });
  }

  @override
  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) {
    final uid = currentUserId().trim();
    if (uid.isEmpty) return Stream.value(const []);

    return _txCollection(uid)
        .where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startInclusive.toUtc()),
        )
        .where(
          'date',
          isLessThan: Timestamp.fromDate(endExclusive.toUtc()),
        )
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(_fromDoc).toList());
  }

  @override
  Future<TransactionEntity> createTransaction(
    TransactionEntity transaction,
  ) async {
    try {
      final uid = _requireUid();
      final docRef = transaction.id.isEmpty
          ? _txCollection(uid).doc()
          : _txCollection(uid).doc(transaction.id);

      final isUsdIncome = transaction.type == TransactionType.income &&
          transaction.currency == CurrencyCode.usd;

      final conversions = isUsdIncome
          ? transaction.conversions
              .map((c) => c.id.isEmpty ? c.copyWith(id: uuid.v4()) : c)
              .toList()
          : const <ConversionEntity>[];

      final now = DateTime.now().toUtc();
      final payload = <String, dynamic>{
        'type': transaction.type.value,
        'amount': transaction.amount,
        'currency': transaction.currency.value,
        'date': Timestamp.fromDate(transaction.date.toUtc()),
        'notes': transaction.notes.trim(),
        'conversions': conversions.map(_conversionToMap).toList(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (transaction.isExpense) {
        payload['title'] = transaction.title.trim();
      } else {
        payload['category'] = transaction.incomeCategory.value;
      }

      await docRef.set(payload);

      return transaction.copyWith(
        id: docRef.id,
        title: transaction.isExpense ? transaction.title.trim() : '',
        category: () =>
            transaction.isExpense ? null : transaction.incomeCategory,
        conversions: conversions,
        createdAt: now,
        updatedAt: now,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw _mapDataError(e, 'Could not save transaction. Please try again.');
    }
  }

  @override
  Future<TransactionEntity> updateTransaction(
    TransactionEntity transaction,
  ) async {
    try {
      final uid = _requireUid();
      final docRef = _txCollection(uid).doc(transaction.id);

      final isUsdIncome = transaction.type == TransactionType.income &&
          transaction.currency == CurrencyCode.usd;

      final payload = <String, dynamic>{
        'type': transaction.type.value,
        'amount': transaction.amount,
        'currency': transaction.currency.value,
        'exchangeRate': FieldValue.delete(),
        'amountUSD': FieldValue.delete(),
        'amountSYP': FieldValue.delete(),
        'date': Timestamp.fromDate(transaction.date.toUtc()),
        'notes': transaction.notes.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (transaction.isExpense) {
        payload['title'] = transaction.title.trim();
        payload['category'] = FieldValue.delete();
      } else {
        payload['title'] = FieldValue.delete();
        payload['category'] = transaction.incomeCategory.value;
      }

      if (!isUsdIncome) {
        payload['conversions'] = const <Map<String, dynamic>>[];
      }

      await docRef.update(payload);

      return transaction.copyWith(
        title: transaction.isExpense ? transaction.title.trim() : '',
        category: () =>
            transaction.isExpense ? null : transaction.incomeCategory,
        conversions: isUsdIncome ? transaction.conversions : const [],
        updatedAt: DateTime.now().toUtc(),
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw _mapDataError(e, 'Could not update transaction. Please try again.');
    }
  }

  @override
  Future<void> deleteTransaction(String id) async {
    try {
      final uid = _requireUid();
      await _txCollection(uid).doc(id).delete();
    } on AppException {
      rethrow;
    } catch (e) {
      throw _mapDataError(e, 'Could not delete transaction. Please try again.');
    }
  }

  @override
  Future<TransactionEntity> addIncomeConversion({
    required String transactionId,
    required ConversionEntity conversion,
  }) async {
    try {
      final uid = _requireUid();
      final docRef = _txCollection(uid).doc(transactionId);

      return await _firestore.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists) {
          throw const NotFoundException('Transaction not found');
        }
        final current = _fromDoc(snap);
        if (!current.isUsdIncome) {
          throw const ValidationException(
            'Conversions are only supported on USD income entries.',
          );
        }
        if (current.convertedUSD + conversion.usdAmount >
            current.amount + AppConstants.conversionTolerance) {
          throw ValidationException(
            'Cannot convert ${AppFormatters.formatUsd(conversion.usdAmount)}. '
            'Remaining unconverted balance is ${AppFormatters.formatUsd(current.remainingUSD)}',
          );
        }

        final entry = conversion.id.isEmpty
            ? conversion.copyWith(id: uuid.v4())
            : conversion;
        final nextConversions = [...current.conversions, entry];

        tx.update(docRef, {
          'title': FieldValue.delete(),
          'category': current.incomeCategory.value,
          'exchangeRate': FieldValue.delete(),
          'amountUSD': FieldValue.delete(),
          'amountSYP': FieldValue.delete(),
          'conversions': nextConversions.map(_conversionToMap).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return current.copyWith(
          title: '',
          category: () => current.incomeCategory,
          conversions: nextConversions,
          updatedAt: DateTime.now().toUtc(),
        );
      });
    } on AppException {
      rethrow;
    } catch (e) {
      throw _mapDataError(e, 'Could not record conversion. Please try again.');
    }
  }

  @override
  Future<TransactionEntity> deleteIncomeConversion({
    required String transactionId,
    required String conversionId,
  }) async {
    try {
      final uid = _requireUid();
      final docRef = _txCollection(uid).doc(transactionId);

      return await _firestore.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists) {
          throw const NotFoundException('Transaction not found');
        }
        final current = _fromDoc(snap);
        final nextConversions =
            current.conversions.where((c) => c.id != conversionId).toList();

        tx.update(docRef, {
          'title': FieldValue.delete(),
          'category': current.incomeCategory.value,
          'exchangeRate': FieldValue.delete(),
          'amountUSD': FieldValue.delete(),
          'amountSYP': FieldValue.delete(),
          'conversions': nextConversions.map(_conversionToMap).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return current.copyWith(
          title: '',
          category: () => current.incomeCategory,
          conversions: nextConversions,
          updatedAt: DateTime.now().toUtc(),
        );
      });
    } on AppException {
      rethrow;
    } catch (e) {
      throw _mapDataError(e, 'Could not remove conversion. Please try again.');
    }
  }

  /// Automatically strips deprecated entry-time rate/snapshot fields (`exchangeRate`,
  /// `amountUSD`, `amountSYP`) and ensures `conversions` exists on older docs once per session.
  Future<void> _maybeSanitizeLegacyDocs(
    String uid,
    QuerySnapshot<Map<String, dynamic>> snap,
  ) async {
    if (_sanitizedUsers.contains(uid) || snap.docs.isEmpty) return;
    _sanitizedUsers.add(uid);

    try {
      final batch = _firestore.batch();
      var dirtyCount = 0;

      for (final doc in snap.docs) {
        final data = doc.data();
        final type = TransactionType.fromValue(data['type'] as String?);
        final isExpense = type == TransactionType.expense;
        final currency = CurrencyCode.fromValue(data['currency'] as String?);
        final isUsdIncome = !isExpense && currency == CurrencyCode.usd;
        final rawConvs = data['conversions'];
        final hasInvalidConvs = rawConvs is! List ||
            (!isUsdIncome && rawConvs.isNotEmpty);
        final hasLegacyFields = data.containsKey('exchangeRate') ||
            data.containsKey('amountUSD') ||
            data.containsKey('amountSYP') ||
            hasInvalidConvs ||
            (isExpense && data.containsKey('category')) ||
            (!isExpense && data.containsKey('title'));

        if (!hasLegacyFields) continue;

        final cleanPatch = <String, dynamic>{
          'exchangeRate': FieldValue.delete(),
          'amountUSD': FieldValue.delete(),
          'amountSYP': FieldValue.delete(),
          if (hasInvalidConvs) 'conversions': const <Map<String, dynamic>>[],
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (isExpense) {
          cleanPatch['category'] = FieldValue.delete();
        } else {
          cleanPatch['title'] = FieldValue.delete();
          cleanPatch['category'] =
              TransactionCategory.fromValue(data['category'] as String?).value;
        }

        batch.update(doc.reference, cleanPatch);
        dirtyCount++;
        if (dirtyCount >= 450) break;
      }

      if (dirtyCount > 0) {
        await batch.commit();
      }
    } catch (_) {
      _sanitizedUsers.remove(uid);
    }
  }

  static Map<String, dynamic> _conversionToMap(ConversionEntity c) => {
        'id': c.id,
        'usdAmount': c.usdAmount,
        'exchangeRate': c.exchangeRate,
        'sypAmount': c.sypAmount,
        'date': Timestamp.fromDate(c.date.toUtc()),
        'notes': c.notes.trim(),
      };

  static TransactionEntity _fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawConversions = (data['conversions'] as List<dynamic>?) ?? const [];
    final type = TransactionType.fromValue(data['type'] as String?);
    final isExpense = type == TransactionType.expense;

    return TransactionEntity(
      id: doc.id,
      title: isExpense ? ((data['title'] as String?) ?? '') : '',
      type: type,
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      currency: CurrencyCode.fromValue(data['currency'] as String?),
      category: isExpense
          ? null
          : TransactionCategory.fromValue(data['category'] as String?),
      date: _parseTimestamp(data['date']) ?? DateTime.now().toUtc(),
      notes: (data['notes'] as String?) ?? '',
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
      conversions: rawConversions.map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        return ConversionEntity(
          id: (map['id'] as String?) ?? '',
          usdAmount: (map['usdAmount'] as num?)?.toDouble() ?? 0,
          exchangeRate: (map['exchangeRate'] as num?)?.toDouble() ??
              AppConstants.defaultExchangeRate,
          sypAmount: (map['sypAmount'] as num?)?.toInt() ?? 0,
          date: _parseTimestamp(map['date']) ?? DateTime.now().toUtc(),
          notes: (map['notes'] as String?) ?? '',
        );
      }).toList(),
    );
  }

  static DateTime? _parseTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is String) return DateTime.tryParse(value)?.toUtc();
    return null;
  }
}
