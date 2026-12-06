import 'package:expense_tracker/core/l10n/app_localizations_ar.dart';
import 'package:expense_tracker/core/l10n/app_localizations_en.dart';
import 'package:expense_tracker/features/auth/domain/entities/app_user.dart';
import 'package:expense_tracker/features/auth/presentation/utils/auth_error_mapper.dart';
import 'package:expense_tracker/features/transactions/data/datasources/local_user_transaction_datasource.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppUser', () {
    test('computes initials and firstName from full name', () {
      const user = AppUser(
        uid: 'u1',
        email: 'hasan@example.com',
        displayName: 'Hasan Sawaf',
      );
      expect(user.firstName, 'Hasan');
      expect(user.initials, 'HS');
    });

    test('falls back cleanly to email prefix when displayName is empty', () {
      const user = AppUser(uid: 'u2', email: 'sara@example.com');
      expect(user.effectiveName, 'sara');
      expect(user.firstName, 'sara');
      expect(user.initials, 'S');
    });
  });

  group('AuthErrorMapper', () {
    final en = AppLocalizationsEn();
    final ar = AppLocalizationsAr();

    test('maps backend error codes and raw messages accurately', () {
      expect(
        AuthErrorMapper.fromCode('invalid-credential'),
        AuthErrorCode.wrongCredentials,
      );
      expect(
        AuthErrorMapper.fromCode('email-already-in-use'),
        AuthErrorCode.emailAlreadyInUse,
      );
      expect(
        AuthErrorMapper.fromCode(
          'unknown',
          rawMessage: 'An internal error has occurred. [ CONFIGURATION_NOT_FOUND ]',
        ),
        AuthErrorCode.serviceUnavailable,
      );
      expect(
        AuthErrorMapper.fromCode('network-request-failed'),
        AuthErrorCode.networkError,
      );
    });

    test('never leaks the word Firebase in any localized error message', () {
      for (final code in AuthErrorCode.values) {
        final enMsg = AuthErrorMapper.localize(code, en);
        final arMsg = AuthErrorMapper.localize(code, ar);

        expect(enMsg.trim().isNotEmpty, isTrue);
        expect(arMsg.trim().isNotEmpty, isTrue);
        expect(enMsg.toLowerCase().contains('firebase'), isFalse);
        expect(arMsg.toLowerCase().contains('firebase'), isFalse);
      }
    });
  });

  group('LocalUserTransactionDataSource (Per-User Isolation)', () {
    test('strictly isolates transactions between distinct users and persists', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      var activeUid = 'user_a';
      final ds = LocalUserTransactionDataSource(
        prefs: prefs,
        currentUserId: () => activeUid,
      );

      final txA = TransactionEntity(
        id: '',
        title: 'User A Groceries',
        type: TransactionType.expense,
        amount: 50,
        currency: CurrencyCode.usd,
        exchangeRate: 15000,
        amountUSD: 50,
        amountSYP: 750000,
        category: TransactionCategory.food,
        date: DateTime.utc(2026, 12, 1),
      );
      await ds.createTransaction(txA);

      // User A sees their entry
      final listA = await ds.watchTransactions().first;
      expect(listA.length, 1);
      expect(listA.first.title, 'User A Groceries');

      // Switch to User B -> must see zero entries from User A
      activeUid = 'user_b';
      final listBInitial = await ds.watchTransactions().first;
      expect(listBInitial, isEmpty);

      // Create User B income entry (title omitted in storage for incomes)
      final txB = TransactionEntity(
        id: '',
        title: '',
        type: TransactionType.income,
        amount: 1000,
        currency: CurrencyCode.usd,
        exchangeRate: 15000,
        amountUSD: 1000,
        amountSYP: 15000000,
        category: TransactionCategory.salary,
        date: DateTime.utc(2026, 12, 2),
      );
      await ds.createTransaction(txB);

      final listB = await ds.watchTransactions().first;
      expect(listB.length, 1);
      expect(listB.first.title, isEmpty);
      expect(listB.first.category, TransactionCategory.salary);

      // Switch back to User A -> User A still sees ONLY User A's entry
      activeUid = 'user_a';
      final listAAgain = await ds.watchTransactions().first;
      expect(listAAgain.length, 1);
      expect(listAAgain.first.title, 'User A Groceries');
    });
  });
}
