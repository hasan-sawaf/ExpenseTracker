import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/validate_transaction_usecase.dart';
import 'package:expense_tracker/features/transactions/presentation/utils/transaction_validation_localizer.dart';
import 'package:get/get.dart';

/// GetX ViewModel for Create Transaction (Add Entry page) and Edit Transaction sheet.
///
/// - **Expenses**: require [title], store `category: null`, and enforce
///   available income balance cap (`amount <= availableBalance`).
/// - **Incomes**: omit [title], require [category] (`salary`, `gift`, or `other`).
/// - **USD -> SYP Exchanges**: handled cleanly on the dedicated Exchange tab.
class TransactionFormController extends GetxController {
  TransactionFormController({
    required this.createTransaction,
    required this.updateTransaction,
    required this.settingsController,
    this.transactionsController,
    this.validator = const ValidateTransactionUseCase(),
  });

  final CreateTransactionUseCase createTransaction;
  final UpdateTransactionUseCase updateTransaction;
  final AppSettingsController settingsController;
  final TransactionsController? transactionsController;
  final ValidateTransactionUseCase validator;

  final RxnString editingId = RxnString();
  final Rx<TransactionType> type = TransactionType.expense.obs;
  final RxString title = ''.obs;
  final RxDouble amount = 0.0.obs;
  final Rx<CurrencyCode> currency = CurrencyCode.syp.obs;
  final Rx<TransactionCategory> category = TransactionCategory.salary.obs;
  final Rx<DateTime> date = DateTime.now().toUtc().obs;
  final RxString notes = ''.obs;

  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();
  final Rxn<ValidationException> validationError = Rxn<ValidationException>();

  /// Incremented when the form is programmatically reset/preloaded so TextEditingControllers sync.
  final RxInt formResetNonce = 0.obs;

  bool get isEditing => editingId.value != null;

  TransactionsController? get _resolvedTxController {
    if (transactionsController != null) return transactionsController;
    return Get.isRegistered<TransactionsController>()
        ? Get.find<TransactionsController>()
        : null;
  }

  /// Live available spendable balance snapshot computed in pure domain logic
  /// using the active exchange rate (excluding the edited transaction when editing).
  AvailableBalanceSnapshot? get availableBalanceSnapshot {
    final txCtrl = _resolvedTxController;
    if (txCtrl == null) return null;
    // Touch rx list length so Obx subscribes cleanly when transactions update.
    final transactions = txCtrl.allTransactions.toList(growable: false);
    return validator.computeAvailableBalance(
      transactions: transactions,
      currentRate: settingsController.dailyRate,
      excludingTransactionId: editingId.value,
    );
  }

  /// Whether the currently typed expense amount exceeds remaining available income.
  bool get exceedsAvailableBalance {
    if (type.value != TransactionType.expense) return false;
    final snap = availableBalanceSnapshot;
    if (snap == null) return false;
    final amt = amount.value;
    if (amt <= 0) return !snap.hasIncome || !snap.hasAvailableBalance;
    if (currency.value == CurrencyCode.usd) {
      return amt > snap.netUsd + 0.001;
    }
    return amt > snap.netSyp + 0.5;
  }

  String? localizedError(
    AppLocalizations l10n,
    SypDenomination sypDenomination, {
    required String languageCode,
  }) {
    final exc = validationError.value;
    if (exc != null) {
      return TransactionValidationLocalizer.localize(
        exc,
        l10n: l10n,
        sypDenomination: sypDenomination,
        languageCode: languageCode,
      );
    }
    return errorMessage.value;
  }

  void _clearErrors() {
    errorMessage.value = null;
    validationError.value = null;
  }

  void prepareQuickAdd(TransactionType targetType) {
    editingId.value = null;
    setType(targetType);
    if (targetType == TransactionType.expense) {
      currency.value = CurrencyCode.syp;
    }
    _clearErrors();
  }

  /// Wipes any in-progress draft or editing state on sign-out / account switch
  /// so one user's typed values never appear for another user.
  void resetForAccountChange() {
    editingId.value = null;
    type.value = TransactionType.expense;
    title.value = '';
    amount.value = 0;
    currency.value = CurrencyCode.syp;
    category.value = TransactionCategory.salary;
    date.value = DateTime.now().toUtc();
    notes.value = '';
    isSubmitting.value = false;
    _clearErrors();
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
    _clearErrors();
    formResetNonce.value++;
  }

  void setType(TransactionType nextType) {
    type.value = nextType;
    if (nextType == TransactionType.income) {
      title.value = '';
      if (!TransactionCategory.incomeCategories.contains(category.value)) {
        category.value = TransactionCategory.salary;
      }
    } else if (!isEditing && amount.value == 0) {
      currency.value = CurrencyCode.syp;
    }
    _clearErrors();
  }

  void setCurrency(CurrencyCode nextCurrency) {
    currency.value = nextCurrency;
    if (nextCurrency == CurrencyCode.syp) {
      amount.value = amount.value.roundToDouble();
    }
    _clearErrors();
  }

  void setQuickDate({required bool yesterday}) {
    final now = DateTime.now().toUtc();
    date.value = yesterday ? now.subtract(const Duration(days: 1)) : now;
  }

  Future<bool> submit() async {
    isSubmitting.value = true;
    _clearErrors();

    try {
      final isExpense = type.value == TransactionType.expense;

      final entity = TransactionEntity(
        id: editingId.value ?? '',
        title: isExpense ? title.value : '',
        type: type.value,
        amount: amount.value,
        currency: currency.value,
        category: isExpense ? null : category.value,
        date: date.value,
        notes: notes.value,
      );

      if (isEditing) {
        await updateTransaction(entity);
      } else {
        await createTransaction(entity);
        // Preserve selected type and currency for rapid consecutive entries
        title.value = '';
        amount.value = 0;
        date.value = DateTime.now().toUtc();
        notes.value = '';
        formResetNonce.value++;
      }

      return true;
    } on ValidationException catch (e) {
      validationError.value = e;
      errorMessage.value = e.message;
      return false;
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
