import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';

/// GetX ViewModel for Create Transaction (Add Entry page) and Edit Transaction sheet.
///
/// - **Expenses**: require [title], store `category: null`.
/// - **Incomes**: omit [title], require [category] (`salary`, `gift`, or `other`).
/// - **USD Income Partial Exchange**: when adding USD income, the user can optionally
///   record how many USD were exchanged to SYP AND MUST enter the actual USD <-> SYP
///   exchange rate used (which may differ from the app's global rate).
class TransactionFormController extends GetxController {
  TransactionFormController({
    required this.createTransaction,
    required this.updateTransaction,
    required this.settingsController,
  });

  final CreateTransactionUseCase createTransaction;
  final UpdateTransactionUseCase updateTransaction;
  final AppSettingsController settingsController;

  final RxnString editingId = RxnString();
  final Rx<TransactionType> type = TransactionType.expense.obs;
  final RxString title = ''.obs;
  final RxDouble amount = 0.0.obs;
  final Rx<CurrencyCode> currency = CurrencyCode.usd.obs;
  final Rx<TransactionCategory> category = TransactionCategory.salary.obs;
  final Rx<DateTime> date = DateTime.now().toUtc().obs;
  final RxString notes = ''.obs;

  // Conditional Immediate USD -> SYP Exchange (Create USD Income only)
  // initialConvertRate starts at 0 so the user explicitly enters the exchange rate used
  // (or taps the quick-fill app-rate chip).
  final RxBool initialConvertEnabled = false.obs;
  final RxDouble initialConvertUsd = 0.0.obs;
  final RxDouble initialConvertRate = 0.0.obs;

  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  /// Incremented when the form is programmatically reset/preloaded so TextEditingControllers sync.
  final RxInt formResetNonce = 0.obs;

  bool get isEditing => editingId.value != null;

  bool get showInitialConvertBox =>
      !isEditing &&
      type.value == TransactionType.income &&
      currency.value == CurrencyCode.usd;

  int? get initialConvertSypPreview {
    if (!initialConvertEnabled.value ||
        initialConvertUsd.value <= 0 ||
        initialConvertRate.value <= 0) {
      return null;
    }
    return CurrencyCalculator.calculateConvertedSyp(
      usdAmount: initialConvertUsd.value,
      exchangeRate: initialConvertRate.value,
    );
  }

  double get initialConvertRemainingUsd => CurrencyCalculator.round2(
        (amount.value - initialConvertUsd.value).clamp(0, amount.value),
      );

  void prepareQuickAdd(TransactionType targetType) {
    editingId.value = null;
    setType(targetType);
    errorMessage.value = null;
  }

  /// Wipes any in-progress draft or editing state on sign-out / account switch
  /// so one user's typed values never appear for another user.
  void resetForAccountChange() {
    editingId.value = null;
    type.value = TransactionType.expense;
    title.value = '';
    amount.value = 0;
    currency.value = CurrencyCode.usd;
    category.value = TransactionCategory.salary;
    date.value = DateTime.now().toUtc();
    notes.value = '';
    initialConvertEnabled.value = false;
    initialConvertUsd.value = 0;
    initialConvertRate.value = 0;
    isSubmitting.value = false;
    errorMessage.value = null;
    formResetNonce.value++;
  }

  void loadForEdit(TransactionEntity tx) {
    editingId.value = tx.id;
    type.value = tx.type;
    title.value = tx.isExpense ? tx.title : '';
    amount.value = tx.amount;
    currency.value = tx.currency;
    category.value = tx.incomeCategory;
    date.value = tx.date.toUtc();
    notes.value = tx.notes;
    initialConvertEnabled.value = false;
    initialConvertUsd.value = 0;
    initialConvertRate.value = 0;
    errorMessage.value = null;
    formResetNonce.value++;
  }

  void setType(TransactionType nextType) {
    type.value = nextType;
    if (nextType == TransactionType.income) {
      title.value = '';
      if (!TransactionCategory.incomeCategories.contains(category.value)) {
        category.value = TransactionCategory.salary;
      }
    } else {
      initialConvertEnabled.value = false;
      initialConvertUsd.value = 0;
      initialConvertRate.value = 0;
    }
    errorMessage.value = null;
  }

  void setCurrency(CurrencyCode nextCurrency) {
    currency.value = nextCurrency;
    if (nextCurrency == CurrencyCode.syp) {
      amount.value = amount.value.roundToDouble();
      initialConvertEnabled.value = false;
      initialConvertUsd.value = 0;
      initialConvertRate.value = 0;
    }
    errorMessage.value = null;
  }

  void setQuickDate({required bool yesterday}) {
    final now = DateTime.now().toUtc();
    date.value = yesterday ? now.subtract(const Duration(days: 1)) : now;
  }

  void toggleInitialConvert(bool enabled) {
    initialConvertEnabled.value = enabled;
    if (!enabled) {
      initialConvertUsd.value = 0;
      initialConvertRate.value = 0;
      formResetNonce.value++;
    }
    errorMessage.value = null;
  }

  void setInitialConvertPercent(double ratio) {
    if (amount.value <= 0) return;
    initialConvertUsd.value = CurrencyCalculator.round2(amount.value * ratio);
    errorMessage.value = null;
    formResetNonce.value++;
  }

  void applyAppRateToInitialConvert() {
    initialConvertRate.value = settingsController.dailyRate;
    errorMessage.value = null;
    formResetNonce.value++;
  }

  Future<bool> submit() async {
    isSubmitting.value = true;
    errorMessage.value = null;

    try {
      final isExpense = type.value == TransactionType.expense;
      final conversions = <ConversionEntity>[];
      if (showInitialConvertBox && initialConvertEnabled.value) {
        conversions.add(
          ConversionEntity(
            id: '',
            usdAmount: initialConvertUsd.value,
            exchangeRate: initialConvertRate.value,
            sypAmount: CurrencyCalculator.calculateConvertedSyp(
              usdAmount: initialConvertUsd.value,
              exchangeRate: initialConvertRate.value,
            ),
            date: date.value,
          ),
        );
      }

      final entity = TransactionEntity(
        id: editingId.value ?? '',
        title: isExpense ? title.value : '',
        type: type.value,
        amount: amount.value,
        currency: currency.value,
        category: isExpense ? null : category.value,
        date: date.value,
        notes: notes.value,
        conversions: conversions,
      );

      if (isEditing) {
        await updateTransaction(entity);
      } else {
        await createTransaction(entity);
        // Preserve selected type and currency for rapid consecutive entries
        title.value = '';
        amount.value = 0;
        initialConvertEnabled.value = false;
        initialConvertUsd.value = 0;
        initialConvertRate.value = 0;
        date.value = DateTime.now().toUtc();
        notes.value = '';
        formResetNonce.value++;
      }

      return true;
    } on AppException catch (e) {
      errorMessage.value = e.message;
      return false;
    } catch (_) {
      errorMessage.value = 'Something went wrong. Please try again.';
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }
}
