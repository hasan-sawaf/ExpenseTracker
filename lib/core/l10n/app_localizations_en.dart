// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Money Tracker';

  @override
  String get appSubtitle =>
      'Income, real spending, and USD ⇄ SYP exchange tracking';

  @override
  String get navOverview => 'Overview & Charts';

  @override
  String get navAdd => 'Add Entry';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get todayRateLabel => 'Today’s Rate';

  @override
  String get rateUnitPrefix => '1 \$ =';

  @override
  String get rateUnitSuffix => 'SYP';

  @override
  String get displayModeLabel => 'View';

  @override
  String get viewBoth => 'USD + SYP';

  @override
  String get viewUSD => 'USD (\$)';

  @override
  String get viewSYP => 'SYP (ل.س)';

  @override
  String get toggleThemeAria => 'Toggle dark or light theme';

  @override
  String get toggleLangAria => 'Switch language between English and Arabic';

  @override
  String get increaseRateAria => 'Increase exchange rate by 500';

  @override
  String get decreaseRateAria => 'Decrease exchange rate by 500';

  @override
  String get usdBtn => 'USD (\$)';

  @override
  String get sypBtn => 'SYP';

  @override
  String get apiChecking => 'Checking...';

  @override
  String get apiOnline => 'Connected';

  @override
  String get apiOffline => 'Offline';

  @override
  String get monthlyOverview => 'Monthly Overview';

  @override
  String get prevMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get currentMonthBtn => 'This Month';

  @override
  String get quickAddExpense => 'Expense';

  @override
  String get quickAddIncome => 'Income';

  @override
  String get totalIncome => 'Total Income';

  @override
  String get totalSpent => 'Total Spent';

  @override
  String get netBalance => 'Net Balance';

  @override
  String get walletsLabel => 'Cash Wallets';

  @override
  String get usdWalletLabel => 'USD Cash:';

  @override
  String get sypWalletLabel => 'SYP Cash:';

  @override
  String incomeVsSpentHint(String pct) {
    return 'Spent $pct% of income';
  }

  @override
  String get noIncomeRecorded => 'No income recorded this month';

  @override
  String get cashFlowTitle => 'Cash Flow';

  @override
  String get flowDaily => 'Daily (This Month)';

  @override
  String get flowMonthly => '6-Month Trend';

  @override
  String get flowIncomeLegend => 'Income';

  @override
  String get flowSpentLegend => 'Spent';

  @override
  String get flowNetLabel => 'Net';

  @override
  String get noChartData => 'No transactions in this period yet.';

  @override
  String get categoryFlowTitle => 'Category Flow';

  @override
  String get breakdownExpenses => 'Expenses';

  @override
  String get breakdownIncome => 'Income';

  @override
  String get noBreakdownData => 'No matching records for this month.';

  @override
  String get usdConversionsTitle => 'USD Income Conversions (USD → SYP)';

  @override
  String get noUsdIncomes => 'No USD income entries for this month.';

  @override
  String convertedSummary(String converted, String total, String syp) {
    return 'Converted $converted / $total → $syp';
  }

  @override
  String remainingUsdLabel(String remaining) {
    return 'Remaining in USD: $remaining';
  }

  @override
  String get convertActionBtn => 'Convert \$ → SYP';

  @override
  String get convertModalTitle => 'Convert USD Income to SYP';

  @override
  String get convertAvailableLabel => 'Available to convert:';

  @override
  String get convertUsdAmountLabel => 'Amount in USD (\$)';

  @override
  String get convertRateLabel => 'Exchange Rate Used (1 \$ = SYP)';

  @override
  String get convertDateLabel => 'Exchange Date';

  @override
  String get convertNotesLabel => 'Note (optional)';

  @override
  String get convertNotesPlaceholder => 'e.g. Exchange office';

  @override
  String convertReceivePreview(String syp) {
    return 'You receive: $syp';
  }

  @override
  String get convertSubmitBtn => 'Record Conversion';

  @override
  String get convertHistoryLabel => 'Recorded Conversions';

  @override
  String get convertAllBtn => 'All Remaining';

  @override
  String get removeConversionAria => 'Remove conversion';

  @override
  String get toastConverted => 'USD → SYP conversion recorded';

  @override
  String get toastConversionDeleted => 'Conversion removed';

  @override
  String get addTransaction => 'Add Transaction';

  @override
  String get addPageSubtitle =>
      'Record a daily expense or new income in USD or SYP';

  @override
  String get recentAdditionsTitle => 'Recent Entries';

  @override
  String get viewAllTransactionsBtn => 'View all';

  @override
  String get todayBtn => 'Today';

  @override
  String get yesterdayBtn => 'Yesterday';

  @override
  String get typeExpense => 'Expense';

  @override
  String get typeIncome => 'Income';

  @override
  String get titleLabel => 'Title';

  @override
  String get titlePlaceholderExpense => 'e.g. Groceries, Taxi, Internet';

  @override
  String get titlePlaceholderIncome => 'e.g. Monthly Salary, Freelance Project';

  @override
  String get amountLabel => 'Amount';

  @override
  String get currencyLabel => 'Currency';

  @override
  String get exchangeRateLabel => 'Day’s Rate (1\$ = SYP)';

  @override
  String get equivalentPrefix => 'Equivalent:';

  @override
  String get categoryLabel => 'Category';

  @override
  String get dateLabel => 'Date';

  @override
  String get notesLabel => 'Notes';

  @override
  String get optionalTag => '(optional)';

  @override
  String get notesPlaceholder => 'Add any details...';

  @override
  String get saveExpenseBtn => 'Add Expense';

  @override
  String get saveIncomeBtn => 'Add Income';

  @override
  String get initialConvertToggle =>
      'Did you exchange part of this USD income to SYP?';

  @override
  String get initialConvertAmountLabel => 'Converted USD (\$)';

  @override
  String get initialConvertRateLabel => 'Rate Used (1\$ = SYP)';

  @override
  String initialConvertSummary(String usd, String syp, String rem) {
    return 'Exchanged $usd → $syp · Kept in USD: $rem';
  }

  @override
  String get historyHeading => 'Transactions';

  @override
  String get searchPlaceholder => 'Search title or notes...';

  @override
  String get searchAria => 'Search transactions';

  @override
  String get filtersBtn => 'Filters';

  @override
  String get filterAll => 'All';

  @override
  String get filterExpenses => 'Expenses';

  @override
  String get filterIncome => 'Income';

  @override
  String get presetAll => 'All Time';

  @override
  String get presetToday => 'Today';

  @override
  String get presetWeek => 'This Week';

  @override
  String get presetMonth => 'This Month';

  @override
  String get allCategories => 'All Categories';

  @override
  String multiCategoriesCount(int count) {
    return '$count categories';
  }

  @override
  String get allCurrencies => 'All Currencies';

  @override
  String get fromDate => 'From';

  @override
  String get toDate => 'To';

  @override
  String get minUsd => 'Min \$';

  @override
  String get maxUsd => 'Max \$';

  @override
  String get sortLabel => 'Sort';

  @override
  String get sortNewest => 'Newest First';

  @override
  String get sortOldest => 'Oldest First';

  @override
  String get sortHighest => 'Highest Amount (\$)';

  @override
  String get sortLowest => 'Lowest Amount (\$)';

  @override
  String get resetFilters => 'Reset';

  @override
  String get filteredIncome => 'Income:';

  @override
  String get filteredSpent => 'Spent:';

  @override
  String get filteredNet => 'Net:';

  @override
  String get loadingText => 'Loading transactions...';

  @override
  String get emptyExpenses =>
      'No transactions match your filters. Try adjusting filters or add one.';

  @override
  String get editTransaction => 'Edit Transaction';

  @override
  String get closeModal => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get editBtn => 'Edit';

  @override
  String get deleteBtn => 'Delete';

  @override
  String get confirmDelete =>
      'Are you sure you want to delete this transaction?';

  @override
  String get confirmDeleteConversion => 'Remove this conversion record?';

  @override
  String rateTag(String rate) {
    return '1\$ = $rate SYP';
  }

  @override
  String get toastAdded => 'Transaction added successfully';

  @override
  String get toastUpdated => 'Transaction updated successfully';

  @override
  String get toastDeleted => 'Transaction deleted';

  @override
  String get toastRateUpdated => 'Default daily rate updated';

  @override
  String get validationClientAmount => 'Please enter an amount greater than 0';

  @override
  String get validationClientTitle => 'Please enter a title';

  @override
  String get validationClientRate => 'Exchange rate must be greater than 0';

  @override
  String get validationConvertExceeds =>
      'Converted USD cannot exceed the income amount';

  @override
  String get catFood => 'Food';

  @override
  String get catTransport => 'Transport';

  @override
  String get catUtilities => 'Utilities';

  @override
  String get catEntertainment => 'Entertainment';

  @override
  String get catShopping => 'Shopping';

  @override
  String get catHealth => 'Health';

  @override
  String get catEducation => 'Education';

  @override
  String get catSalary => 'Salary';

  @override
  String get catFreelance => 'Freelance';

  @override
  String get catBusiness => 'Business';

  @override
  String get catGift => 'Gift';

  @override
  String get catInvestment => 'Investment';

  @override
  String get catOther => 'Other';

  @override
  String get sypSymbol => 'SYP';
}
