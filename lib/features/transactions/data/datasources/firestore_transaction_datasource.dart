import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/features/transactions/data/datasources/transaction_remote_datasource.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:uuid/uuid.dart';

/// Cloud Firestore implementation of [TransactionRemoteDataSource].
///
/// Stores every user's financial data privately under `users/{uid}/transactions/{txId}`
/// and their profile preferences under `users/{uid}`, matching `firestore.rules`.
class FirestoreTransactionDataSource implements TransactionRemoteDataSource {
  FirestoreTransactionDataSource({
    required this.currentUserId,
    FirebaseFirestore? firestore,
    this.uuid = const Uuid(),
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String Function() currentUserId;
  final FirebaseFirestore _firestore;
  final Uuid uuid;

  String _requireUid() {
    final uid = currentUserId().trim();
    if (uid.isEmpty) {
      throw const ValidationException('Sign in required to access your data.');
    }
    return uid;
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _txCollection(String uid) =>
      _userDoc(uid).collection('transactions');

  /// Creates or merges the authenticated user's profile and preferences.
  Future<void> upsertUserProfile({
    String? displayName,
    String? email,
    double? defaultDailyRate,
    String? displayCurrency,
    bool isInitialCreate = false,
  }) async {
    final uid = currentUserId().trim();
    if (uid.isEmpty) return;
    try {
      final data = <String, dynamic>{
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
      if (displayCurrency != null &&
          const ['both', 'USD', 'SYP'].contains(displayCurrency)) {
        data['displayCurrency'] = displayCurrency;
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
        .map((snap) => snap.docs.map(_fromDoc).toList());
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
        'exchangeRate': transaction.exchangeRate,
        'amountUSD': transaction.amountUSD,
        'amountSYP': transaction.amountSYP,
        'category': transaction.category.value,
        'date': Timestamp.fromDate(transaction.date.toUtc()),
        'notes': transaction.notes.trim(),
        'conversions': conversions.map(_conversionToMap).toList(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      // Expense requires a title; income relies strictly on category (no title field stored).
      if (transaction.isExpense) {
        payload['title'] = transaction.title.trim();
      }
      await docRef.set(payload);

      return transaction.copyWith(
        id: docRef.id,
        title: transaction.isExpense ? transaction.title.trim() : '',
        conversions: conversions,
        createdAt: now,
        updatedAt: now,
      );
    } on AppException {
      rethrow;
    } catch (_) {
      throw const FirestoreDataException(
        'Could not save transaction. Please try again.',
      );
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
        'exchangeRate': transaction.exchangeRate,
        'amountUSD': transaction.amountUSD,
        'amountSYP': transaction.amountSYP,
        'category': transaction.category.value,
        'date': Timestamp.fromDate(transaction.date.toUtc()),
        'notes': transaction.notes.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Expenses require title; incomes remove any title field from the backend document.
      if (transaction.isExpense) {
        payload['title'] = transaction.title.trim();
      } else {
        payload['title'] = FieldValue.delete();
      }

      // Satisfy schema invariant if a USD income is converted to another type/currency.
      if (!isUsdIncome) {
        payload['conversions'] = const <Map<String, dynamic>>[];
      }

      await docRef.update(payload);

      return transaction.copyWith(
        title: transaction.isExpense ? transaction.title.trim() : '',
        conversions: isUsdIncome ? transaction.conversions : const [],
        updatedAt: DateTime.now().toUtc(),
      );
    } on AppException {
      rethrow;
    } catch (_) {
      throw const FirestoreDataException(
        'Could not update transaction. Please try again.',
      );
    }
  }

  @override
  Future<void> deleteTransaction(String id) async {
    try {
      final uid = _requireUid();
      await _txCollection(uid).doc(id).delete();
    } on AppException {
      rethrow;
    } catch (_) {
      throw const FirestoreDataException(
        'Could not delete transaction. Please try again.',
      );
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
            'Cannot convert \$${conversion.usdAmount}. '
            'Remaining unconverted balance is \$${current.remainingUSD}',
          );
        }

        final entry = conversion.id.isEmpty
            ? conversion.copyWith(id: uuid.v4())
            : conversion;
        final nextConversions = [...current.conversions, entry];

        tx.update(docRef, {
          'title': FieldValue.delete(),
          'conversions': nextConversions.map(_conversionToMap).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return current.copyWith(
          title: '',
          conversions: nextConversions,
          updatedAt: DateTime.now().toUtc(),
        );
      });
    } on AppException {
      rethrow;
    } catch (_) {
      throw const FirestoreDataException(
        'Could not record conversion. Please try again.',
      );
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
          'conversions': nextConversions.map(_conversionToMap).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return current.copyWith(
          title: '',
          conversions: nextConversions,
          updatedAt: DateTime.now().toUtc(),
        );
      });
    } on AppException {
      rethrow;
    } catch (_) {
      throw const FirestoreDataException(
        'Could not remove conversion. Please try again.',
      );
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

    return TransactionEntity(
      id: doc.id,
      title: (data['title'] as String?) ?? '',
      type: TransactionType.fromValue(data['type'] as String?),
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      currency: CurrencyCode.fromValue(data['currency'] as String?),
      exchangeRate: (data['exchangeRate'] as num?)?.toDouble() ??
          AppConstants.defaultExchangeRate,
      amountUSD: (data['amountUSD'] as num?)?.toDouble() ?? 0,
      amountSYP: (data['amountSYP'] as num?)?.toDouble() ?? 0,
      category: TransactionCategory.fromValue(data['category'] as String?),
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
