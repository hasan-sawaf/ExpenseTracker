import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';

/// Maps pure-domain [ValidationException] instances to localized EN/AR user-facing
/// strings respecting active SYP denomination (Old vs New SYP).
abstract final class TransactionValidationLocalizer {
  static String localize(
    ValidationException exception, {
    required AppLocalizations l10n,
    required SypDenomination sypDenomination,
    required String languageCode,
  }) {
    switch (exception.code) {
      case TransactionValidationCode.titleRequired:
        return l10n.validationExpenseTitleRequired;
      case TransactionValidationCode.amountMustBePositive:
        return l10n.validationAmountPositive;
      case TransactionValidationCode.notesTooLong:
        return l10n.validationNotesTooLong;
      case TransactionValidationCode.noIncomeAvailable:
        return l10n.validationNoIncomeForExpense;
      case TransactionValidationCode.expenseExceedsBalance:
        final usdText = AppFormatters.formatUsd(exception.availableUsd ?? 0);
        final sypText = AppFormatters.formatSyp(
          exception.availableSyp ?? 0,
          languageCode: languageCode,
          sypDenomination: sypDenomination,
        );
        return l10n.validationExpenseExceedsBalance(usdText, sypText);
      case TransactionValidationCode.incomeEditBelowExpenses:
        return l10n.validationIncomeReduceBlocked;
      case TransactionValidationCode.incomeDeleteWithExpenses:
        return l10n.validationIncomeDeleteBlocked;
      case TransactionValidationCode.conversionExceedsIncome:
      case TransactionValidationCode.generic:
        return exception.message;
    }
  }
}
