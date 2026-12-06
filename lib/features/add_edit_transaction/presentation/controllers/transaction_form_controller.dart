import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';

/// GetX ViewModel for Create Transaction (Add Entry page) and Edit Transaction sheet.
///
/// - **Expenses**: require [title], store `category: null`.
/// - **Incomes**: omit [title], require [category] (`salary`, `gift`, or `other`).
/// - **USD -> SYP Exchanges**: handled cleanly on the dedicated Exchange tab.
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

  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  /// Incremented when the form is programmatically reset/preloaded so TextEditingControllers sync.
  final RxInt formResetNonce = 0.obs;

  bool get isEditing => editingId.value != null;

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
    }
    errorMessage.value = null;
  }

  void setCurrency(CurrencyCode nextCurrency) {
    currency.value = nextCurrency;
    if (nextCurrency == CurrencyCode.syp) {
      amount.value = amount.value.roundToDouble();
    }
    errorMessage.value = null;
  }

  void setQuickDate({required bool yesterday}) {
    final now = DateTime.now().toUtc();
    date.value = yesterday ? now.subtract(const Duration(days: 1)) : now;
  }

  Future<bool> submit() async {
    isSubmitting.value = true;
    errorMessage.value = null;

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
