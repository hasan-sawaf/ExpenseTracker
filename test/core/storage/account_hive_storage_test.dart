import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

Uint8List _testKeyFor(String uidHash) {
  final seed = utf8.encode(uidHash);
  return Uint8List.fromList(
    List<int>.generate(32, (i) => (seed[i % seed.length] + i * 13) & 0xFF),
  );
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_isolation_test_');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('strictly isolates encrypted Hive boxes per account and closes prior scope', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final storage = AccountHiveStorage(
      secureStorage: SecureStorageService(),
      legacyPrefs: prefs,
      keyProvider: (uidHash) async => _testKeyFor(uidHash),
    );

    // 1. Open User A and write data + account preferences
    await storage.openForUser('user_a');
    expect(storage.activeUid, 'user_a');
    expect(Hive.isBoxOpen(AccountHiveStorage.txBoxName('user_a')), isTrue);

    final txA = TransactionEntity(
      id: 'tx_a_1',
      title: 'User A Rent',
      type: TransactionType.expense,
      amount: 250,
      currency: CurrencyCode.usd,
      date: DateTime.utc(2026, 12, 5),
    );
    await storage.putTransaction('user_a', txA);
    await storage.saveDailyRate('user_a', 16500);
    await storage.saveBalanceCurrency('user_a', CurrencyCode.syp);

    // Cross-account write while user_a is active must throw SessionMismatchException
    await expectLater(
      storage.putTransaction('user_b', txA),
      throwsA(isA<SessionMismatchException>()),
    );

    // 2. Switch to User B -> User A boxes MUST be closed from RAM
    await storage.openForUser('user_b');
    expect(storage.activeUid, 'user_b');
    expect(Hive.isBoxOpen(AccountHiveStorage.txBoxName('user_a')), isFalse);
    expect(Hive.isBoxOpen(AccountHiveStorage.outboxBoxName('user_a')), isFalse);
    expect(Hive.isBoxOpen(AccountHiveStorage.prefsBoxName('user_a')), isFalse);
    expect(Hive.isBoxOpen(AccountHiveStorage.txBoxName('user_b')), isTrue);

    // User B sees zero data or settings from User A
    expect(storage.readTransactions('user_b'), isEmpty);
    expect(storage.readDailyRate('user_b'), isNull);
    expect(storage.readBalanceCurrency('user_b'), isNull);

    // 3. Close & reopen User A (simulating app restart) -> User A data persists cleanly
    await storage.closeActiveScope();
    expect(storage.hasOpenScope, isFalse);

    await storage.openForUser('user_a');
    final restored = storage.readTransactions('user_a');
    expect(restored.length, 1);
    expect(restored.first.id, 'tx_a_1');
    expect(restored.first.title, 'User A Rent');
    expect(storage.readDailyRate('user_a'), 16500);
    expect(storage.readBalanceCurrency('user_a'), CurrencyCode.syp);

    // 4. Deleting User A's cache does not affect User B
    await storage.openForUser('user_b');
    await storage.putTransaction(
      'user_b',
      TransactionEntity(
        id: 'tx_b_1',
        title: '',
        type: TransactionType.income,
        amount: 500,
        currency: CurrencyCode.usd,
        category: TransactionCategory.salary,
        date: DateTime.utc(2026, 12, 6),
      ),
    );
    await storage.deleteUserCache('user_a');

    expect(storage.readTransactions('user_b').length, 1);
    await storage.openForUser('user_a');
    expect(storage.readTransactions('user_a'), isEmpty);

    await storage.dispose();
  });

  test('migrates legacy SharedPreferences local transactions into Hive once', () async {
    final legacyList = [
      {
        'id': 'legacy_1',
        'title': 'Legacy Coffee',
        'type': 'expense',
        'amount': 4.5,
        'currency': 'USD',
        'date': '2026-12-01T10:00:00.000Z',
        'notes': 'from prefs',
        'conversions': <dynamic>[],
      },
    ];
    SharedPreferences.setMockInitialValues({
      '${AppConstants.prefLocalTransactionsPrefix}legacy_uid':
          jsonEncode(legacyList),
    });
    final prefs = await SharedPreferences.getInstance();

    final storage = AccountHiveStorage(
      secureStorage: SecureStorageService(),
      legacyPrefs: prefs,
      keyProvider: (uidHash) async => _testKeyFor(uidHash),
    );

    await storage.openForUser('legacy_uid');
    final items = storage.readTransactions('legacy_uid');
    expect(items.length, 1);
    expect(items.first.id, 'legacy_1');
    expect(items.first.title, 'Legacy Coffee');
    expect(
      prefs.getString('${AppConstants.prefLocalTransactionsPrefix}legacy_uid'),
      isNull,
    );

    await storage.dispose();
  });
}
