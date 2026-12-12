import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/sync/cloud_sync_gateway.dart';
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
class FirestoreTransactionDataSource
    implements TransactionRemoteDataSource, CloudSyncGateway {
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
    if (error is TimeoutException) {
      debugPrint('Cloud storage timeout: $error');
      return const FirestoreDataException(
        'No internet connection. Please try again when online.',
        code: 'deadline-exceeded',
      );
    }
    if (error is FirebaseException) {
      debugPrint('Cloud storage error [${error.code}]: ${error.message}');
      switch (error.code) {
        case 'unauthenticated':
          return FirestoreDataException(
            'Your session expired. Please sign in again.',
            code: error.code,
          );
        case 'unavailable':
        case 'deadline-exceeded':
          return FirestoreDataException(
            'No internet connection. Please try again when online.',
            code: error.code,
          );
        case 'permission-denied':
          return FirestoreDataException(
            'Permission denied while saving data. Please check your account and try again.',
            code: error.code,
          );
        case 'not-found':
          return FirestoreDataException(
            'Document not found.',
            code: error.code,
          );
      }
      return FirestoreDataException(fallbackMessage, code: error.code);
    } else {
      debugPrint('Unexpected storage error: $error');
    }
    return FirestoreDataException(fallbackMessage);
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _txCollection(String uid) =>
      _userDoc(uid).collection('transactions');

  DocumentReference<Map<String, dynamic>> _authDirectoryDoc(String emailHash) =>
      _firestore.collection('auth_directory').doc(emailHash);

  /// Fetches the cloud provider/deleted-status record for [emailHash], or
  /// `null` if none exists or if the remote rules/network make it unavailable.
  Future<({String provider, String status, String ownerUid})?> fetchAuthPolicy(
    String emailHash,
  ) async {
    final normalizedHash = emailHash.trim();
    if (normalizedHash.isEmpty) return null;
    try {
      final snap = await _authDirectoryDoc(normalizedHash)
          .get()
          .timeout(const Duration(seconds: 6));
      if (!snap.exists) return null;
      final data = snap.data();
      if (data == null) return null;
      final provider = (data['provider'] as String?) ?? '';
      final status = (data['status'] as String?) ?? 'active';
      final ownerUid = (data['ownerUid'] as String?) ?? '';
      if (provider.isEmpty) return null;
      return (provider: provider, status: status, ownerUid: ownerUid);
    } on FirebaseException catch (e) {
      debugPrint('Auth directory read skipped [${e.code}]: ${e.message}');
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Registers an active provider entry for [emailHash] if not already set.
  /// No-ops gracefully if offline or if directory rules are not deployed yet.
  Future<void> tryRegisterActiveAuthPolicy({
    required String emailHash,
    required String provider,
    required String uid,
  }) async {
    final normalizedHash = emailHash.trim();
    final normalizedUid = uid.trim();
    if (normalizedHash.isEmpty || normalizedUid.isEmpty) return;
    try {
      final ref = _authDirectoryDoc(normalizedHash);
      final snap = await ref.get().timeout(const Duration(seconds: 6));
      if (snap.exists) return;
      await ref.set({
        'provider': provider,
        'status': 'active',
        'ownerUid': normalizedUid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      debugPrint('Auth directory register skipped [${e.code}]: ${e.message}');
    } catch (_) {
      // Best-effort cloud directory write.
    }
  }

  /// Marks [emailHash] as permanently `deleted` in cloud `auth_directory`.
  Future<void> tryMarkAuthPolicyDeleted({
    required String emailHash,
    required String provider,
    required String uid,
  }) async {
    final normalizedHash = emailHash.trim();
    final normalizedUid = uid.trim();
    if (normalizedHash.isEmpty || normalizedUid.isEmpty) return;
    try {
      final ref = _authDirectoryDoc(normalizedHash);
      final snap = await ref.get().timeout(const Duration(seconds: 6));
      if (snap.exists) {
        final data = snap.data() ?? const <String, dynamic>{};
        if (data['status'] == 'deleted') return;
        await ref.update({
          'provider': (data['provider'] as String?) ?? provider,
          'status': 'deleted',
          'ownerUid': (data['ownerUid'] as String?) ?? normalizedUid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Ensure rules-compliant active creation then irreversible delete lock.
        await ref.set({
          'provider': provider,
          'status': 'active',
          'ownerUid': normalizedUid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        await ref.update({
          'provider': provider,
          'status': 'deleted',
          'ownerUid': normalizedUid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseException catch (e) {
      debugPrint('Auth directory delete lock skipped [${e.code}]: ${e.message}');
    } catch (_) {
      // Best-effort cloud lock.
    }
  }

  /// Permanently deletes all Firestore transactions and profile document for [uid].
  Future<void> deleteAllUserData(String uid) async {
    final normalizedUid = uid.trim();
    if (normalizedUid.isEmpty) return;
    try {
      final txColl = _txCollection(normalizedUid);
      while (true) {
        final snap = await txColl.limit(400).get();
        if (snap.docs.isEmpty) break;
        final batch = _firestore.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        if (snap.docs.length < 400) break;
      }

      final userRef = _userDoc(normalizedUid);
      final userSnap = await userRef.get();
      if (userSnap.exists) {
        await userRef.delete();
      }
    } on AppException {
      rethrow;
    } catch (e) {
      throw _mapDataError(e, 'Could not wipe your cloud data. Please try again.');
    }
  }

  @override
  void resetSessionState() {
    _sanitizedUsers.clear();
  }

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
      await upsertUserProfileForUid(
        uid: uid,
        displayName: displayName,
        email: email,
        defaultDailyRate: defaultDailyRate,
        isInitialCreate: isInitialCreate,
      );
    } catch (_) {
      // Non-fatal preference sync failure; local settings remain authoritative offline.
    }
  }

  @override
  Future<void> upsertUserProfileForUid({
    required String uid,
    String? displayName,
    String? email,
    double? defaultDailyRate,
    bool isInitialCreate = false,
  }) async {
    final normalizedUid = uid.trim();
    if (normalizedUid.isEmpty) return;
    try {
      final docRef = _userDoc(normalizedUid);
      final existing = await docRef
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 10));
      final prev = existing.data() ?? const <String, dynamic>{};

      // Write a strictly allowlisted full document so any deprecated legacy
      // fields (e.g. `displayCurrency`) are removed automatically and
      // `isValidUserProfile` + `isCreatedAtImmutable` always pass in Rules.
      final cleanDoc = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final existingCreatedAt = prev['createdAt'];
      if (existingCreatedAt is Timestamp) {
        cleanDoc['createdAt'] = existingCreatedAt;
      } else if (isInitialCreate || !existing.exists) {
        cleanDoc['createdAt'] = FieldValue.serverTimestamp();
      }

      final nextName = displayName != null
          ? displayName.trim()
          : (prev['displayName'] is String
              ? (prev['displayName'] as String).trim()
              : null);
      if (nextName != null && nextName.isNotEmpty) {
        cleanDoc['displayName'] =
            nextName.length > 120 ? nextName.substring(0, 120) : nextName;
      }

      final nextEmail = (email != null && email.trim().isNotEmpty)
          ? email.trim()
          : (prev['email'] is String ? (prev['email'] as String).trim() : null);
      if (nextEmail != null &&
          nextEmail.isNotEmpty &&
          nextEmail.length <= 200) {
        cleanDoc['email'] = nextEmail;
      }

      final prevRate = (prev['defaultDailyRate'] as num?)?.toDouble();
      final nextRate = (defaultDailyRate != null && defaultDailyRate > 0)
          ? defaultDailyRate
          : (prevRate != null && prevRate > 0 ? prevRate : null);
      if (nextRate != null) {
        cleanDoc['defaultDailyRate'] = nextRate;
      }

      await docRef.set(cleanDoc).timeout(const Duration(seconds: 10));
    } catch (e) {
      throw _mapDataError(e, 'Could not sync profile preferences.');
    }
  }

  @override
  Future<double?> fetchUserDailyRate(String uid) async {
    final normalizedUid = uid.trim();
    if (normalizedUid.isEmpty) return null;
    try {
      final snap = await _userDoc(normalizedUid)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 6));
      if (!snap.exists) return null;
      final rate = (snap.data()?['defaultDailyRate'] as num?)?.toDouble();
      return (rate != null && rate > 0) ? rate : null;
    } catch (e) {
      throw _mapDataError(e, 'Could not load cloud profile preferences.');
    }
  }

  @override
  Stream<double?> watchUserDailyRate(String uid) {
    final normalizedUid = uid.trim();
    if (normalizedUid.isEmpty) return const Stream<double?>.empty();

    return _userDoc(normalizedUid)
        .snapshots()
        .where((snap) => !snap.metadata.isFromCache)
        .map((snap) {
      if (!snap.exists) return null;
      final rate = (snap.data()?['defaultDailyRate'] as num?)?.toDouble();
      return (rate != null && rate > 0) ? rate : null;
    });
  }

  @override
  Stream<List<TransactionEntity>> watchTransactionsForUid(String uid) {
    final normalizedUid = uid.trim();
    if (normalizedUid.isEmpty) return Stream.value(const []);

    return _txCollection(normalizedUid)
        .orderBy('date', descending: true)
        .snapshots()
        // Never treat Firestore's empty local cache snapshot (with persistence
        // disabled) as authoritative server state — otherwise launching offline
        // or on Wi-Fi without internet would reconcile `[]` and wipe Hive cache.
        .where((snap) => !snap.metadata.isFromCache)
        .map((snap) {
      unawaited(_maybeSanitizeLegacyDocs(normalizedUid, snap));
      return snap.docs.map(_fromDoc).toList();
    });
  }

  @override
  Future<void> upsertFullTransaction({
    required String uid,
    required TransactionEntity transaction,
  }) async {
    try {
      final normalizedUid = uid.trim();
      if (normalizedUid.isEmpty) {
        throw const ValidationException('Sign in required to sync data.');
      }

      final docRef = _txCollection(normalizedUid).doc(transaction.id);
      final existing = await docRef
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 10));

      final isUsdIncome = transaction.type == TransactionType.income &&
          transaction.currency == CurrencyCode.usd;

      final conversions = isUsdIncome
          ? transaction.conversions
              .map((c) => c.id.isEmpty ? c.copyWith(id: uuid.v4()) : c)
              .toList()
          : const <ConversionEntity>[];

      final payload = <String, dynamic>{
        'type': transaction.type.value,
        'amount': transaction.amount,
        'currency': transaction.currency.value,
        'date': Timestamp.fromDate(transaction.date.toUtc()),
        'notes': transaction.notes.trim(),
        'conversions': conversions.map(_conversionToMap).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (transaction.isExpense) {
        payload['title'] = transaction.title.trim();
      } else {
        payload['category'] = transaction.incomeCategory.value;
      }

      // Preserve immutable `createdAt` when updating an existing cloud doc so
      // `isCreatedAtImmutable()` in Firestore Security Rules always passes.
      if (existing.exists) {
        final existingCreatedAt = existing.data()?['createdAt'];
        if (existingCreatedAt is Timestamp) {
          payload['createdAt'] = existingCreatedAt;
        }
      } else {
        payload['createdAt'] = transaction.createdAt != null
            ? Timestamp.fromDate(transaction.createdAt!.toUtc())
            : FieldValue.serverTimestamp();
      }

      await docRef.set(payload).timeout(const Duration(seconds: 10));
    } on AppException {
      rethrow;
    } catch (e) {
      throw _mapDataError(e, 'Could not sync transaction. Please try again.');
    }
  }

  @override
  Future<void> deleteTransactionForUid({
    required String uid,
    required String transactionId,
  }) async {
    try {
      final normalizedUid = uid.trim();
      if (normalizedUid.isEmpty) {
        throw const ValidationException('Sign in required to sync data.');
      }
      await _txCollection(normalizedUid)
          .doc(transactionId)
          .delete()
          .timeout(const Duration(seconds: 10));
    } on AppException {
      rethrow;
    } catch (e) {
      throw _mapDataError(e, 'Could not delete transaction. Please try again.');
    }
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() {
    final uid = currentUserId().trim();
    return watchTransactionsForUid(uid);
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
        .where((snap) => !snap.metadata.isFromCache)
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
