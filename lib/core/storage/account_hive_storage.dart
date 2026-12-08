import 'dart:async';
import 'dart:convert';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/core/storage/transaction_hive_codec.dart';
import 'package:expense_tracker/features/settings/data/models/live_exchange_rate_model.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Strictly per-account AES-256 encrypted Hive CE local storage manager.
///
/// Enforces **complete multi-account isolation**:
/// 1. Every user UID gets its own isolated namespace of three Hive boxes:
///    - `tx_<uidHash>`: cached [TransactionEntity] records keyed by transaction ID.
///    - `outbox_<uidHash>`: FIFO pending cloud sync operations keyed by op ID.
///    - `prefs_<uidHash>`: account-scoped settings (`dailyRate`, `balanceCurrency`,
///      `lastSyncedAt`, `outboxSeq`).
/// 2. Each account's boxes are encrypted with a dedicated 256-bit AES key stored
///    in [SecureStorageService] (Android KeyStore / iOS Keychain).
/// 3. **Only ONE user scope may ever be open in memory at a time.** Opening a new
///    account deterministically flushes and closes the previous account's boxes first.
/// 4. Every read/write asserts the caller's expected UID matches [activeUid].
class AccountHiveStorage {
  AccountHiveStorage({
    required this.secureStorage,
    this.legacyPrefs,
    this.keyProvider,
  });

  final SecureStorageService secureStorage;
  final SharedPreferences? legacyPrefs;
  final Future<Uint8List> Function(String uidHash)? keyProvider;

  static const String _prefDailyRate = 'daily_rate';
  static const String _prefManualDailyRate = 'manual_daily_rate';
  static const String _prefSypDenomination = 'syp_denomination';
  static const String _prefExchangeRateMode = 'exchange_rate_mode';
  static const String _prefLiveFeedSource = 'live_feed_source';
  static const String _prefCachedLiveRate = 'cached_live_rate';
  static const String _prefBalanceCurrency = 'balance_currency';
  static const String _prefLastSyncedAt = 'last_synced_at';
  static const String _prefOutboxSequence = 'outbox_seq';
  static const String _prefMigratedLegacy = 'migrated_legacy_v1';

  String? _activeUid;
  String? _activeUidHash;
  Box<Map<dynamic, dynamic>>? _txBox;
  Box<Map<dynamic, dynamic>>? _outboxBox;
  Box<dynamic>? _prefsBox;

  final StreamController<String?> _txChangeBus =
      StreamController<String?>.broadcast();
  final StreamController<String?> _outboxChangeBus =
      StreamController<String?>.broadcast();

  String? get activeUid => _activeUid;
  bool get hasOpenScope =>
      _activeUid != null &&
      (_txBox?.isOpen ?? false) &&
      (_outboxBox?.isOpen ?? false) &&
      (_prefsBox?.isOpen ?? false);

  /// Deterministic, filesystem-safe 16-char hex namespace hash for [uid].
  static String hashUid(String uid) {
    final bytes = utf8.encode('expense_tracker_uid_v1::$uid');
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (final b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 ^= (b + 17);
      h2 = (h2 * 0x85ebca6b) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}';
  }

  static String txBoxName(String uid) => 'tx_${hashUid(uid)}';
  static String outboxBoxName(String uid) => 'outbox_${hashUid(uid)}';
  static String prefsBoxName(String uid) => 'prefs_${hashUid(uid)}';

  /// Opens the isolated AES-256 encrypted Hive boxes exclusively for [uid].
  ///
  /// If another account's boxes are currently open, they are flushed and closed
  /// first so two accounts never coexist in memory.
  Future<void> openForUser(String uid) async {
    final normalized = uid.trim();
    if (normalized.isEmpty) {
      await closeActiveScope();
      return;
    }

    if (_activeUid == normalized && hasOpenScope) {
      return;
    }

    // Always tear down any previous user's open boxes before opening the next.
    await closeActiveScope();

    final uidHash = hashUid(normalized);
    final keyBytes = keyProvider != null
        ? await keyProvider!(uidHash)
        : await secureStorage.getOrCreateHiveKey(uidHash);
    final cipher = HiveAesCipher(keyBytes);

    final txBox = await _openBoxSafe<Map<dynamic, dynamic>>(
      txBoxName(normalized),
      cipher: cipher,
    );
    final outboxBox = await _openBoxSafe<Map<dynamic, dynamic>>(
      outboxBoxName(normalized),
      cipher: cipher,
    );
    final prefsBox = await _openBoxSafe<dynamic>(
      prefsBoxName(normalized),
      cipher: cipher,
    );

    _activeUid = normalized;
    _activeUidHash = uidHash;
    _txBox = txBox;
    _outboxBox = outboxBox;
    _prefsBox = prefsBox;

    await _maybeMigrateLegacyLocalTransactions(normalized);

    _txChangeBus.add(normalized);
    _outboxChangeBus.add(normalized);
  }

  /// Deterministically flushes and closes the currently open user's boxes from RAM.
  ///
  /// The encrypted box files remain safely on disk for that user's next login.
  Future<void> closeActiveScope() async {
    final txBox = _txBox;
    final outboxBox = _outboxBox;
    final prefsBox = _prefsBox;

    // Detach references synchronously BEFORE awaiting disk flush/close so no
    // concurrent caller can read stale boxes while close is in flight.
    _activeUid = null;
    _activeUidHash = null;
    _txBox = null;
    _outboxBox = null;
    _prefsBox = null;

    _txChangeBus.add(null);
    _outboxChangeBus.add(null);

    await _closeBoxSafe(txBox);
    await _closeBoxSafe(outboxBox);
    await _closeBoxSafe(prefsBox);
  }

  /// Permanently deletes all on-disk Hive boxes and the encryption key for [uid].
  Future<void> deleteUserCache(String uid) async {
    final normalized = uid.trim();
    if (normalized.isEmpty) return;

    if (_activeUid == normalized) {
      await closeActiveScope();
    }

    final names = [
      txBoxName(normalized),
      outboxBoxName(normalized),
      prefsBoxName(normalized),
    ];
    for (final name in names) {
      if (Hive.isBoxOpen(name)) {
        await Hive.box<dynamic>(name).close();
      }
      await Hive.deleteBoxFromDisk(name);
    }
    if (keyProvider == null) {
      await secureStorage.deleteHiveKey(hashUid(normalized));
    }
  }

  // ---------------------------------------------------------------------------
  // Transactions Box Operations (strictly guarded by expectedUid)
  // ---------------------------------------------------------------------------

  Box<Map<dynamic, dynamic>> _requireTxBox(String expectedUid) {
    if (_activeUid != expectedUid || _txBox == null || !_txBox!.isOpen) {
      throw const SessionMismatchException();
    }
    return _txBox!;
  }

  Box<Map<dynamic, dynamic>> _requireOutboxBox(String expectedUid) {
    if (_activeUid != expectedUid ||
        _outboxBox == null ||
        !_outboxBox!.isOpen) {
      throw const SessionMismatchException();
    }
    return _outboxBox!;
  }

  Box<dynamic> _requirePrefsBox(String expectedUid) {
    if (_activeUid != expectedUid || _prefsBox == null || !_prefsBox!.isOpen) {
      throw const SessionMismatchException();
    }
    return _prefsBox!;
  }

  /// Returns all cached transactions for [expectedUid], sorted newest first.
  List<TransactionEntity> readTransactions(String expectedUid) {
    if (_activeUid != expectedUid || _txBox == null || !_txBox!.isOpen) {
      return const [];
    }
    final list = <TransactionEntity>[];
    for (final raw in _txBox!.values) {
      try {
        list.add(TransactionHiveCodec.fromMap(raw));
      } catch (e) {
        debugPrint('Skipping malformed cached transaction: $e');
      }
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  TransactionEntity? readTransactionById(String expectedUid, String id) {
    if (_activeUid != expectedUid || _txBox == null || !_txBox!.isOpen) {
      return null;
    }
    final raw = _txBox!.get(id);
    if (raw == null) return null;
    try {
      return TransactionHiveCodec.fromMap(raw);
    } catch (_) {
      return null;
    }
  }

  /// Streams live transaction snapshots exclusively for [expectedUid].
  ///
  /// Immediately yields the current cached list (0ms offline read) and stops
  /// cleanly as soon as the active account changes or signs out.
  Stream<List<TransactionEntity>> watchTransactions(String expectedUid) async* {
    if (_activeUid != expectedUid || !hasOpenScope) {
      yield const [];
      return;
    }
    yield readTransactions(expectedUid);
    await for (final changedUid in _txChangeBus.stream) {
      if (changedUid != expectedUid || _activeUid != expectedUid) {
        return;
      }
      yield readTransactions(expectedUid);
    }
  }

  Future<void> putTransaction(String expectedUid, TransactionEntity tx) async {
    final box = _requireTxBox(expectedUid);
    await box.put(tx.id, TransactionHiveCodec.toMap(tx));
    await box.flush();
    _txChangeBus.add(expectedUid);
  }

  Future<void> deleteTransaction(String expectedUid, String txId) async {
    final box = _requireTxBox(expectedUid);
    await box.delete(txId);
    await box.flush();
    _txChangeBus.add(expectedUid);
  }

  /// Reconciles an authoritative cloud snapshot into [expectedUid]'s local Hive
  /// cache while strictly preserving any transaction IDs in [protectedPendingIds].
  Future<void> reconcileCloudTransactions({
    required String expectedUid,
    required List<TransactionEntity> cloudTransactions,
    required Set<String> protectedPendingIds,
  }) async {
    final box = _requireTxBox(expectedUid);
    final cloudById = <String, TransactionEntity>{
      for (final tx in cloudTransactions) tx.id: tx,
    };

    var mutated = false;

    // 1. Upsert all cloud transactions that do NOT have pending local mutations.
    final toPut = <String, Map<String, dynamic>>{};
    for (final entry in cloudById.entries) {
      if (protectedPendingIds.contains(entry.key)) continue;
      toPut[entry.key] = TransactionHiveCodec.toMap(entry.value);
    }
    if (toPut.isNotEmpty) {
      await box.putAll(toPut);
      mutated = true;
    }

    // 2. Remove local cached records deleted on another device (unless pending locally).
    final keysToRemove = <dynamic>[];
    for (final key in box.keys) {
      final id = key.toString();
      if (!cloudById.containsKey(id) && !protectedPendingIds.contains(id)) {
        keysToRemove.add(key);
      }
    }
    if (keysToRemove.isNotEmpty) {
      await box.deleteAll(keysToRemove);
      mutated = true;
    }

    if (mutated) {
      await box.flush();
      _txChangeBus.add(expectedUid);
    }
  }

  // ---------------------------------------------------------------------------
  // Outbox Queue Operations (strictly guarded by expectedUid)
  // ---------------------------------------------------------------------------

  Stream<String?> get outboxChanges => _outboxChangeBus.stream;

  int readOutboxCount(String expectedUid) {
    if (_activeUid != expectedUid ||
        _outboxBox == null ||
        !_outboxBox!.isOpen) {
      return 0;
    }
    return _outboxBox!.length;
  }

  List<Map<String, dynamic>> readRawOutbox(String expectedUid) {
    if (_activeUid != expectedUid ||
        _outboxBox == null ||
        !_outboxBox!.isOpen) {
      return const [];
    }
    return _outboxBox!.values
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<int> nextOutboxSequence(String expectedUid) async {
    final prefs = _requirePrefsBox(expectedUid);
    final current = (prefs.get(_prefOutboxSequence) as int?) ?? 0;
    final next = current + 1;
    await prefs.put(_prefOutboxSequence, next);
    return next;
  }

  Future<void> putOutboxEntry(
    String expectedUid,
    String opId,
    Map<String, dynamic> data,
  ) async {
    final box = _requireOutboxBox(expectedUid);
    await box.put(opId, data);
    await box.flush();
    _outboxChangeBus.add(expectedUid);
  }

  Future<void> deleteOutboxEntries(
    String expectedUid,
    Iterable<String> opIds,
  ) async {
    final box = _requireOutboxBox(expectedUid);
    final list = opIds.toList();
    if (list.isEmpty) return;
    await box.deleteAll(list);
    await box.flush();
    _outboxChangeBus.add(expectedUid);
  }

  // ---------------------------------------------------------------------------
  // Account-Scoped Preferences (`dailyRate`, `balanceCurrency`, `lastSyncedAt`)
  // ---------------------------------------------------------------------------

  double? readDailyRate(String expectedUid) {
    if (_activeUid != expectedUid || _prefsBox == null || !_prefsBox!.isOpen) {
      return null;
    }
    final raw = _prefsBox!.get(_prefDailyRate);
    if (raw is num && raw > 0) return raw.toDouble();
    return null;
  }

  Future<void> saveDailyRate(String expectedUid, double rate) async {
    final box = _requirePrefsBox(expectedUid);
    await box.put(_prefDailyRate, rate);
    await box.flush();
  }

  double? readManualDailyRate(String expectedUid) {
    if (_activeUid != expectedUid || _prefsBox == null || !_prefsBox!.isOpen) {
      return null;
    }
    final raw = _prefsBox!.get(_prefManualDailyRate);
    if (raw is num && raw > 0) return raw.toDouble();
    return null;
  }

  Future<void> saveManualDailyRate(String expectedUid, double rate) async {
    final box = _requirePrefsBox(expectedUid);
    await box.put(_prefManualDailyRate, rate);
    await box.flush();
  }

  SypDenomination? readSypDenomination(String expectedUid) {
    if (_activeUid != expectedUid || _prefsBox == null || !_prefsBox!.isOpen) {
      return null;
    }
    final raw = _prefsBox!.get(_prefSypDenomination) as String?;
    if (raw == null || raw.isEmpty) return null;
    return SypDenomination.fromValue(raw);
  }

  Future<void> saveSypDenomination(
    String expectedUid,
    SypDenomination unit,
  ) async {
    final box = _requirePrefsBox(expectedUid);
    await box.put(_prefSypDenomination, unit.value);
    await box.flush();
  }

  ExchangeRateMode? readExchangeRateMode(String expectedUid) {
    if (_activeUid != expectedUid || _prefsBox == null || !_prefsBox!.isOpen) {
      return null;
    }
    final raw = _prefsBox!.get(_prefExchangeRateMode) as String?;
    if (raw == null || raw.isEmpty) return null;
    return ExchangeRateMode.fromValue(raw);
  }

  Future<void> saveExchangeRateMode(
    String expectedUid,
    ExchangeRateMode mode,
  ) async {
    final box = _requirePrefsBox(expectedUid);
    await box.put(_prefExchangeRateMode, mode.value);
    await box.flush();
  }

  ExchangeRateFeedSource? readLiveFeedSource(String expectedUid) {
    if (_activeUid != expectedUid || _prefsBox == null || !_prefsBox!.isOpen) {
      return null;
    }
    final raw = _prefsBox!.get(_prefLiveFeedSource) as String?;
    if (raw == null || raw.isEmpty) return null;
    return ExchangeRateFeedSource.fromValue(raw);
  }

  Future<void> saveLiveFeedSource(
    String expectedUid,
    ExchangeRateFeedSource source,
  ) async {
    final box = _requirePrefsBox(expectedUid);
    await box.put(_prefLiveFeedSource, source.value);
    await box.flush();
  }

  LiveExchangeRateEntity? readCachedLiveRate(String expectedUid) {
    if (_activeUid != expectedUid || _prefsBox == null || !_prefsBox!.isOpen) {
      return null;
    }
    final raw = _prefsBox!.get(_prefCachedLiveRate);
    if (raw is Map) {
      return LiveExchangeRateModel.fromCacheJson(raw);
    }
    return null;
  }

  Future<void> saveCachedLiveRate(
    String expectedUid,
    LiveExchangeRateEntity rate,
  ) async {
    final box = _requirePrefsBox(expectedUid);
    await box.put(_prefCachedLiveRate, LiveExchangeRateModel.toCacheJson(rate));
    await box.flush();
  }

  CurrencyCode? readBalanceCurrency(String expectedUid) {
    if (_activeUid != expectedUid || _prefsBox == null || !_prefsBox!.isOpen) {
      return null;
    }
    final raw = _prefsBox!.get(_prefBalanceCurrency) as String?;
    if (raw == null || raw.isEmpty) return null;
    return CurrencyCode.fromValue(raw);
  }

  Future<void> saveBalanceCurrency(
    String expectedUid,
    CurrencyCode currency,
  ) async {
    final box = _requirePrefsBox(expectedUid);
    await box.put(_prefBalanceCurrency, currency.value);
    await box.flush();
  }

  DateTime? readLastSyncedAt(String expectedUid) {
    if (_activeUid != expectedUid || _prefsBox == null || !_prefsBox!.isOpen) {
      return null;
    }
    final raw = _prefsBox!.get(_prefLastSyncedAt) as String?;
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  Future<void> saveLastSyncedAt(String expectedUid, DateTime syncedAt) async {
    final box = _requirePrefsBox(expectedUid);
    await box.put(_prefLastSyncedAt, syncedAt.toUtc().toIso8601String());
    await box.flush();
  }

  /// Active box hash exposed for diagnostics/tests.
  String? get activeUidHash => _activeUidHash;

  Future<void> dispose() async {
    await closeActiveScope();
    await _txChangeBus.close();
    await _outboxChangeBus.close();
  }

  // ---------------------------------------------------------------------------
  // Internal Helpers
  // ---------------------------------------------------------------------------

  Future<Box<T>> _openBoxSafe<T>(
    String name, {
    required HiveCipher cipher,
  }) async {
    try {
      if (Hive.isBoxOpen(name)) {
        await Hive.box<dynamic>(name).close();
      }
      return await Hive.openBox<T>(name, encryptionCipher: cipher);
    } catch (e) {
      // Recover cleanly if an old/corrupted box file cannot be decrypted.
      debugPrint('Recovering Hive box "$name" after open error: $e');
      await Hive.deleteBoxFromDisk(name);
      return Hive.openBox<T>(name, encryptionCipher: cipher);
    }
  }

  Future<void> _closeBoxSafe(Box<dynamic>? box) async {
    if (box == null || !box.isOpen) return;
    try {
      await box.flush();
      await box.close();
    } catch (e) {
      debugPrint('Hive close warning: $e');
    }
  }

  /// One-time migration of any legacy local SharedPreferences transactions for [uid].
  Future<void> _maybeMigrateLegacyLocalTransactions(String uid) async {
    final prefs = legacyPrefs;
    final prefsBox = _prefsBox;
    final txBox = _txBox;
    if (prefs == null || prefsBox == null || txBox == null) return;
    if (prefsBox.get(_prefMigratedLegacy) == true) return;

    final legacyKey = '${AppConstants.prefLocalTransactionsPrefix}$uid';
    final raw = prefs.getString(legacyKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        final migrated = <String, Map<String, dynamic>>{};
        for (final item in decoded.whereType<Map<dynamic, dynamic>>()) {
          final entity = TransactionHiveCodec.fromMap(item);
          if (entity.id.isNotEmpty && !txBox.containsKey(entity.id)) {
            migrated[entity.id] = TransactionHiveCodec.toMap(entity);
          }
        }
        if (migrated.isNotEmpty) {
          await txBox.putAll(migrated);
          await txBox.flush();
        }
        await prefs.remove(legacyKey);
      } catch (e) {
        debugPrint('Legacy transaction migration skipped for $uid: $e');
      }
    }
    await prefsBox.put(_prefMigratedLegacy, true);
  }
}
