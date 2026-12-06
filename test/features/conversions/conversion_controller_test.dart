import 'package:expense_tracker/features/conversions/presentation/controllers/conversion_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/validate_transaction_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTxRepo extends Mock implements TransactionRepository {}

void main() {
  test('blocks exchanging from the start when 100% of USD income is already exchanged', () async {
    final repo = _MockTxRepo();
    const validator = ValidateTransactionUseCase();

    final fullyExchangedIncome = TransactionEntity(
      id: 'usd_inc_100',
      title: '',
      type: TransactionType.income,
      amount: 100,
      currency: CurrencyCode.usd,
      category: TransactionCategory.salary,
      date: DateTime.utc(2026, 12, 6),
      conversions: [
        ConversionEntity(
          id: 'c1',
          usdAmount: 100,
          exchangeRate: 15000,
          sypAmount: 1500000,
          date: DateTime.utc(2026, 12, 6),
        ),
      ],
    );

    final ctrl = ConversionController(
      initialIncome: fullyExchangedIncome,
      appDailyRate: 15000,
      addIncomeConversion: AddIncomeConversionUseCase(repo, validator),
      deleteIncomeConversion: DeleteIncomeConversionUseCase(repo),
    );

    expect(ctrl.isFullyExchanged, isTrue);
    expect(ctrl.income.value.remainingUSD, 0);

    ctrl.usdAmount.value = 10;
    ctrl.exchangeRate.value = 15000;
    final ok = await ctrl.recordConversion();

    expect(ok, isFalse);
    expect(ctrl.errorMessage.value, isNotNull);
    verifyZeroInteractions(repo);
  });
}
