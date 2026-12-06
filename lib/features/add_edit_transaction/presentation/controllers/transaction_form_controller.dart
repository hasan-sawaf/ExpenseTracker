import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';

/// GetX ViewModel for Create Transaction (Add Entry page) and Edit Transaction sheet.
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
  final RxDouble exchangeRate = 15000.0.obs;
  final Rx<TransactionCategory> category = TransactionCategory.food.obs;
  final Rx<DateTime> date = DateTime.now().toUtc().obs;
  final RxString notes = ''.obs;

  // Conditional Immediate USD -> SYP Conversion (Create USD Income only)
  final RxBool initialConvertEnabled = false.obs;
  final RxDouble initialConvertUsd = 0.0.obs;
  final RxDouble initialConvertRate = 15000.0.obs;

  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  /// Incremented when the form is programmatically reset/preloaded so TextEditingControllers sync.
  final RxInt formResetNonce = 0.obs;

  Worker? _rateSyncWorker;

  bool get isEditing => editingId.value != null;

  bool get showInitialConvertBox =>
      !isEditing &&
      type.value == TransactionType.income &&
      currency.value == CurrencyCode.usd;

  double? get equivalentPreviewValue {
    if (amount.value <= 0 || exchangeRate.value <= 0) return null;
    final res = CurrencyCalculator.calculate(
      amount: amount.value,
      currency: currency.value,
      exchangeRate: exchangeRate.value,
    );
    return currency.value == CurrencyCode.syp ? res.amountUSD : res.amountSYP;
  }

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

  @override
  void onInit() {
    super.onInit();
    final rate = settingsController.dailyRate;
    exchangeRate.value = rate;
    initialConvertRate.value = rate;

    _rateSyncWorker = ever(settingsController.settings, (s) {
      if (!isEditing) {
        exchangeRate.value = s.dailyRate;
        initialConvertRate.value = s.dailyRate;
        formResetNonce.value++;
      }
    });
  }

  void prepareQuickAdd(TransactionType targetType) {
    editingId.value = null;
    setType(targetType);
    errorMessage.value = null;
  }

  void loadForEdit(TransactionEntity tx) {
    editingId.value = tx.id;
    type.value = tx.type;
    title.value = tx.title;
    amount.value = tx.amount;
    currency.value = tx.currency;
    exchangeRate.value = tx.exchangeRate;
    category.value = tx.category;
    date.value = tx.date.toUtc();
    notes.value = tx.notes;
    initialConvertEnabled.value = false;
    initialConvertUsd.value = 0;
    errorMessage.value = null;
    formResetNonce.value++;
  }

  void setType(TransactionType nextType) {
    type.value = nextType;
    final valid = TransactionCategory.forType(nextType);
    if (!valid.contains(category.value)) {
      category.value = valid.first;
    }
    if (nextType == TransactionType.income) {
      title.value = '';
    } else {
      initialConvertEnabled.value = false;
      initialConvertUsd.value = 0;
    }
    errorMessage.value = null;
  }

  void setCurrency(CurrencyCode nextCurrency) {
    currency.value = nextCurrency;
    if (nextCurrency != CurrencyCode.usd) {
      initialConvertEnabled.value = false;
      initialConvertUsd.value = 0;
    }
    errorMessage.value = null;
  }

  void setQuickDate({required bool yesterday}) {
    final now = DateTime.now().toUtc();
    date.value = yesterday ? now.subtract(const Duration(days: 1)) : now;
  }

  void toggleInitialConvert(bool enabled) {
    initialConvertEnabled.value = enabled;
    if (enabled) {
      initialConvertRate.value = exchangeRate.value > 0
          ? exchangeRate.value
          : settingsController.dailyRate;
    }
  }

  void setInitialConvertPercent(double ratio) {
    if (amount.value <= 0) return;
    initialConvertUsd.value = CurrencyCalculator.round2(amount.value * ratio);
    formResetNonce.value++;
  }

  Future<bool> submit() async {
    isSubmitting.value = true;
    errorMessage.value = null;

    try {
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

      final values = CurrencyCalculator.calculate(
        amount: amount.value > 0 ? amount.value : 0,
        currency: currency.value,
        exchangeRate: exchangeRate.value > 0 ? exchangeRate.value : 1,
      );

      final entity = TransactionEntity(
        id: editingId.value ?? '',
        title: type.value == TransactionType.expense ? title.value : '',
        type: type.value,
        amount: amount.value,
        currency: currency.value,
        exchangeRate: exchangeRate.value,
        amountUSD: values.amountUSD,
        amountSYP: values.amountSYP,
        category: category.value,
        date: date.value,
        notes: notes.value,
        conversions: conversions,
      );

      if (isEditing) {
        await updateTransaction(entity);
      } else {
        await createTransaction(entity);
        // Preserve selected type and currency for rapid consecutive entries
        final rate = settingsController.dailyRate;
        title.value = '';
        amount.value = 0;
        exchangeRate.value = rate;
        initialConvertEnabled.value = false;
        initialConvertUsd.value = 0;
        initialConvertRate.value = rate;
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

  @override
  void onClose() {
    _rateSyncWorker?.dispose();
    super.onClose();
  }
}
