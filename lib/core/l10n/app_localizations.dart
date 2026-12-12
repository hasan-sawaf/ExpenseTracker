import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// App Title: ExpenseTracker
  ///
  /// In en, this message translates to:
  /// **'ExpenseTracker'**
  String get appTitle;

  /// App Subtitle: Income, real spending, and USD ⇄ SYP exchange tracking
  ///
  /// In en, this message translates to:
  /// **'Income, real spending, and USD ⇄ SYP exchange tracking'**
  String get appSubtitle;

  /// Nav Overview: Overview & Charts
  ///
  /// In en, this message translates to:
  /// **'Overview & Charts'**
  String get navOverview;

  /// Nav Add: Add Entry
  ///
  /// In en, this message translates to:
  /// **'Add Entry'**
  String get navAdd;

  /// Nav Transactions: Transactions
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get navTransactions;

  /// Today Rate Label: Today’s Rate
  ///
  /// In en, this message translates to:
  /// **'Today’s Rate'**
  String get todayRateLabel;

  /// Rate Unit Prefix: 1 $ =
  ///
  /// In en, this message translates to:
  /// **'1 \$ ='**
  String get rateUnitPrefix;

  /// Rate Unit Suffix: SYP
  ///
  /// In en, this message translates to:
  /// **'SYP'**
  String get rateUnitSuffix;

  /// Display Mode Label: View
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get displayModeLabel;

  /// View Both: USD + SYP
  ///
  /// In en, this message translates to:
  /// **'USD + SYP'**
  String get viewBoth;

  /// View USD: USD ($)
  ///
  /// In en, this message translates to:
  /// **'USD (\$)'**
  String get viewUSD;

  /// View SYP: SYP (ل.س)
  ///
  /// In en, this message translates to:
  /// **'SYP (ل.س)'**
  String get viewSYP;

  /// Toggle Theme Aria: Toggle dark or light theme
  ///
  /// In en, this message translates to:
  /// **'Toggle dark or light theme'**
  String get toggleThemeAria;

  /// Toggle Lang Aria: Switch language between English and Arabic
  ///
  /// In en, this message translates to:
  /// **'Switch language between English and Arabic'**
  String get toggleLangAria;

  /// Increase Rate Aria: Increase exchange rate by 500
  ///
  /// In en, this message translates to:
  /// **'Increase exchange rate by 500'**
  String get increaseRateAria;

  /// Decrease Rate Aria: Decrease exchange rate by 500
  ///
  /// In en, this message translates to:
  /// **'Decrease exchange rate by 500'**
  String get decreaseRateAria;

  /// Usd Btn: USD ($)
  ///
  /// In en, this message translates to:
  /// **'USD (\$)'**
  String get usdBtn;

  /// Syp Btn: SYP
  ///
  /// In en, this message translates to:
  /// **'SYP'**
  String get sypBtn;

  /// Api Checking: Checking...
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get apiChecking;

  /// Api Online: Connected
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get apiOnline;

  /// Api Offline: Offline
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get apiOffline;

  /// Monthly Overview: Monthly Overview
  ///
  /// In en, this message translates to:
  /// **'Monthly Overview'**
  String get monthlyOverview;

  /// Prev Month: Previous month
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get prevMonth;

  /// Next Month: Next month
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// Current Month Btn: This Month
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get currentMonthBtn;

  /// Quick Add Expense: Expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get quickAddExpense;

  /// Quick Add Income: Income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get quickAddIncome;

  /// Total Income: Total Income
  ///
  /// In en, this message translates to:
  /// **'Total Income'**
  String get totalIncome;

  /// Total Spent: Total Spent
  ///
  /// In en, this message translates to:
  /// **'Total Spent'**
  String get totalSpent;

  /// Net Balance: Net Balance
  ///
  /// In en, this message translates to:
  /// **'Net Balance'**
  String get netBalance;

  /// Wallets Label: Cash Wallets
  ///
  /// In en, this message translates to:
  /// **'Cash Wallets'**
  String get walletsLabel;

  /// Usd Wallet Label: USD Cash:
  ///
  /// In en, this message translates to:
  /// **'USD Cash:'**
  String get usdWalletLabel;

  /// Syp Wallet Label: SYP Cash:
  ///
  /// In en, this message translates to:
  /// **'SYP Cash:'**
  String get sypWalletLabel;

  /// Income Vs Spent Hint: Spent {pct}% of income
  ///
  /// In en, this message translates to:
  /// **'Spent {pct}% of income'**
  String incomeVsSpentHint(String pct);

  /// No Income Recorded: No income recorded this month
  ///
  /// In en, this message translates to:
  /// **'No income recorded this month'**
  String get noIncomeRecorded;

  /// Cash Flow Title: Cash Flow
  ///
  /// In en, this message translates to:
  /// **'Cash Flow'**
  String get cashFlowTitle;

  /// Flow Daily: Daily (This Month)
  ///
  /// In en, this message translates to:
  /// **'Daily (This Month)'**
  String get flowDaily;

  /// Flow Monthly: 6-Month Trend
  ///
  /// In en, this message translates to:
  /// **'6-Month Trend'**
  String get flowMonthly;

  /// Flow Income Legend: Income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get flowIncomeLegend;

  /// Flow Spent Legend: Spent
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get flowSpentLegend;

  /// Flow Net Label: Net
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get flowNetLabel;

  /// No Chart Data: No transactions in this period yet.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period yet.'**
  String get noChartData;

  /// Category Flow Title: Category Flow
  ///
  /// In en, this message translates to:
  /// **'Category Flow'**
  String get categoryFlowTitle;

  /// Breakdown Expenses: Expenses
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get breakdownExpenses;

  /// Breakdown Income: Income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get breakdownIncome;

  /// No Breakdown Data: No matching records for this month.
  ///
  /// In en, this message translates to:
  /// **'No matching records for this month.'**
  String get noBreakdownData;

  /// Usd Conversions Title: USD Income Exchanges (USD → SYP)
  ///
  /// In en, this message translates to:
  /// **'USD Income Exchanges (USD → SYP)'**
  String get usdConversionsTitle;

  /// No Usd Incomes: No USD income entries for this month.
  ///
  /// In en, this message translates to:
  /// **'No USD income entries for this month.'**
  String get noUsdIncomes;

  /// Converted Summary: Exchanged {converted} / {total} → {syp}
  ///
  /// In en, this message translates to:
  /// **'Exchanged {converted} / {total} → {syp}'**
  String convertedSummary(String converted, String total, String syp);

  /// Remaining Usd Label: Remaining in USD: {remaining}
  ///
  /// In en, this message translates to:
  /// **'Remaining in USD: {remaining}'**
  String remainingUsdLabel(String remaining);

  /// Convert Action Btn: Exchange $ → SYP
  ///
  /// In en, this message translates to:
  /// **'Exchange \$ → SYP'**
  String get convertActionBtn;

  /// Convert Modal Title: Exchange USD Income to SYP
  ///
  /// In en, this message translates to:
  /// **'Exchange USD Income to SYP'**
  String get convertModalTitle;

  /// Convert Available Label: Available in USD:
  ///
  /// In en, this message translates to:
  /// **'Available in USD:'**
  String get convertAvailableLabel;

  /// Convert Usd Amount Label: Exchanged USD ($)
  ///
  /// In en, this message translates to:
  /// **'Exchanged USD (\$)'**
  String get convertUsdAmountLabel;

  /// Convert Rate Label: Exchange Rate (1$ = SYP)
  ///
  /// In en, this message translates to:
  /// **'Exchange Rate (1\$ = SYP)'**
  String get convertRateLabel;

  /// Convert Date Label: Exchange Date
  ///
  /// In en, this message translates to:
  /// **'Exchange Date'**
  String get convertDateLabel;

  /// Convert Notes Label: Note (optional)
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get convertNotesLabel;

  /// Convert Notes Placeholder: e.g. Exchange office
  ///
  /// In en, this message translates to:
  /// **'e.g. Exchange office'**
  String get convertNotesPlaceholder;

  /// Convert Receive Preview: You receive: {syp}
  ///
  /// In en, this message translates to:
  /// **'You receive: {syp}'**
  String convertReceivePreview(String syp);

  /// Convert Submit Btn: Record Exchange
  ///
  /// In en, this message translates to:
  /// **'Record Exchange'**
  String get convertSubmitBtn;

  /// Convert History Label: Recorded Exchanges
  ///
  /// In en, this message translates to:
  /// **'Recorded Exchanges'**
  String get convertHistoryLabel;

  /// Convert All Btn: All Remaining
  ///
  /// In en, this message translates to:
  /// **'All Remaining'**
  String get convertAllBtn;

  /// Remove Conversion Aria: Remove exchange
  ///
  /// In en, this message translates to:
  /// **'Remove exchange'**
  String get removeConversionAria;

  /// Toast Converted: USD → SYP exchange recorded
  ///
  /// In en, this message translates to:
  /// **'Exchanged successfully'**
  String get toastConverted;

  /// Toast Conversion Deleted: Exchange removed
  ///
  /// In en, this message translates to:
  /// **'Exchange removed'**
  String get toastConversionDeleted;

  /// Add Transaction: Add Transaction
  ///
  /// In en, this message translates to:
  /// **'Add Transaction'**
  String get addTransaction;

  /// Add Page Subtitle: Record a daily expense or new income in USD or SYP
  ///
  /// In en, this message translates to:
  /// **'Record a daily expense or new income in USD or SYP'**
  String get addPageSubtitle;

  /// Recent Additions Title: Recent Entries
  ///
  /// In en, this message translates to:
  /// **'Recent Entries'**
  String get recentAdditionsTitle;

  /// View All Transactions Btn: View all
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAllTransactionsBtn;

  /// Today Btn: Today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayBtn;

  /// Yesterday Btn: Yesterday
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterdayBtn;

  /// Type Expense: Expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get typeExpense;

  /// Type Income: Income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get typeIncome;

  /// Title Label: Title
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// Title Placeholder Expense: e.g. Groceries, Taxi, Internet
  ///
  /// In en, this message translates to:
  /// **'e.g. Groceries, Taxi, Internet'**
  String get titlePlaceholderExpense;

  /// Title Placeholder Income: e.g. Monthly Salary, Freelance Project
  ///
  /// In en, this message translates to:
  /// **'e.g. Monthly Salary, Freelance Project'**
  String get titlePlaceholderIncome;

  /// Amount Label: Amount
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// Currency Label: Currency
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// Exchange Rate Label: Current Rate (1$ = SYP)
  ///
  /// In en, this message translates to:
  /// **'Current Rate (1\$ = SYP)'**
  String get exchangeRateLabel;

  /// Equivalent Prefix: Equivalent:
  ///
  /// In en, this message translates to:
  /// **'Equivalent:'**
  String get equivalentPrefix;

  /// Category Label: Category
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// Date Label: Date
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// Notes Label: Notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesLabel;

  /// Optional Tag: (optional)
  ///
  /// In en, this message translates to:
  /// **'(optional)'**
  String get optionalTag;

  /// Notes Placeholder: Add any details...
  ///
  /// In en, this message translates to:
  /// **'Add any details...'**
  String get notesPlaceholder;

  /// Save Expense Btn: Add Expense
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get saveExpenseBtn;

  /// Save Income Btn: Add Income
  ///
  /// In en, this message translates to:
  /// **'Add Income'**
  String get saveIncomeBtn;

  /// Initial Convert Toggle: Did you exchange part of this USD income to SYP?
  ///
  /// In en, this message translates to:
  /// **'Did you exchange part of this USD income to SYP?'**
  String get initialConvertToggle;

  /// Initial Convert Amount Label: Exchanged USD ($)
  ///
  /// In en, this message translates to:
  /// **'Exchanged USD (\$)'**
  String get initialConvertAmountLabel;

  /// Initial Convert Rate Label: Exchange Rate (1$ = SYP)
  ///
  /// In en, this message translates to:
  /// **'Exchange Rate (1\$ = SYP)'**
  String get initialConvertRateLabel;

  /// Initial Convert Summary: In hand: {rem} USD + {syp} (exchanged {usd})
  ///
  /// In en, this message translates to:
  /// **'In hand: {rem} USD + {syp} (exchanged {usd})'**
  String initialConvertSummary(String usd, String syp, String rem);

  /// Use App Rate Chip: Use app rate ({rate})
  ///
  /// In en, this message translates to:
  /// **'Use app rate ({rate})'**
  String useAppRateChip(String rate);

  /// History Heading: Transactions
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get historyHeading;

  /// Search Placeholder: Search title or notes...
  ///
  /// In en, this message translates to:
  /// **'Search title or notes...'**
  String get searchPlaceholder;

  /// Search Aria: Search transactions
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get searchAria;

  /// Filters Btn: Filters
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filtersBtn;

  /// Filter All: All
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// Filter Expenses: Expenses
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get filterExpenses;

  /// Filter Income: Income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get filterIncome;

  /// Preset All: All Time
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get presetAll;

  /// Preset Today: Today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get presetToday;

  /// Preset Week: This Week
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get presetWeek;

  /// Preset Month: This Month
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get presetMonth;

  /// All Categories: All Categories
  ///
  /// In en, this message translates to:
  /// **'All Categories'**
  String get allCategories;

  /// Multi Categories Count: {count} categories
  ///
  /// In en, this message translates to:
  /// **'{count} categories'**
  String multiCategoriesCount(int count);

  /// All Currencies: All Currencies
  ///
  /// In en, this message translates to:
  /// **'All Currencies'**
  String get allCurrencies;

  /// From Date: From
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromDate;

  /// To Date: To
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toDate;

  /// Min Usd: Min $
  ///
  /// In en, this message translates to:
  /// **'Min \$'**
  String get minUsd;

  /// Max Usd: Max $
  ///
  /// In en, this message translates to:
  /// **'Max \$'**
  String get maxUsd;

  /// Sort Label: Sort
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortLabel;

  /// Sort Newest: Newest First
  ///
  /// In en, this message translates to:
  /// **'Newest First'**
  String get sortNewest;

  /// Sort Oldest: Oldest First
  ///
  /// In en, this message translates to:
  /// **'Oldest First'**
  String get sortOldest;

  /// Sort Highest: Highest Amount ($)
  ///
  /// In en, this message translates to:
  /// **'Highest Amount (\$)'**
  String get sortHighest;

  /// Sort Lowest: Lowest Amount ($)
  ///
  /// In en, this message translates to:
  /// **'Lowest Amount (\$)'**
  String get sortLowest;

  /// Reset Filters: Reset
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetFilters;

  /// Filtered Income: Income:
  ///
  /// In en, this message translates to:
  /// **'Income:'**
  String get filteredIncome;

  /// Filtered Spent: Spent:
  ///
  /// In en, this message translates to:
  /// **'Spent:'**
  String get filteredSpent;

  /// Filtered Net: Net:
  ///
  /// In en, this message translates to:
  /// **'Net:'**
  String get filteredNet;

  /// Loading Text: Loading transactions...
  ///
  /// In en, this message translates to:
  /// **'Loading transactions...'**
  String get loadingText;

  /// Empty Expenses: No transactions match your filters. Try adjusting filters or add one.
  ///
  /// In en, this message translates to:
  /// **'No transactions match your filters. Try adjusting filters or add one.'**
  String get emptyExpenses;

  /// Edit Transaction: Edit Transaction
  ///
  /// In en, this message translates to:
  /// **'Edit Transaction'**
  String get editTransaction;

  /// Close Modal: Close
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeModal;

  /// Cancel: Cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Save Changes: Save Changes
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// Edit Btn: Edit
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editBtn;

  /// Delete Btn: Delete
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteBtn;

  /// Confirm Delete: Are you sure you want to delete this transaction?
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this transaction?'**
  String get confirmDelete;

  /// Confirm Delete Conversion: Remove this conversion record?
  ///
  /// In en, this message translates to:
  /// **'Remove this conversion record?'**
  String get confirmDeleteConversion;

  /// Rate Tag: 1$ = {rate} SYP
  ///
  /// In en, this message translates to:
  /// **'1\$ = {rate} SYP'**
  String rateTag(String rate);

  /// Toast Added: Transaction added successfully
  ///
  /// In en, this message translates to:
  /// **'Transaction added successfully'**
  String get toastAdded;

  /// Toast Updated: Transaction updated successfully
  ///
  /// In en, this message translates to:
  /// **'Transaction updated successfully'**
  String get toastUpdated;

  /// Toast Deleted: Transaction deleted
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get toastDeleted;

  /// Toast Rate Updated: Exchange rate updated
  ///
  /// In en, this message translates to:
  /// **'Exchange rate updated'**
  String get toastRateUpdated;

  /// Validation Client Amount: Please enter an amount greater than 0
  ///
  /// In en, this message translates to:
  /// **'Please enter an amount greater than 0'**
  String get validationClientAmount;

  /// Validation Client Title: Please enter a title
  ///
  /// In en, this message translates to:
  /// **'Please enter a title'**
  String get validationClientTitle;

  /// Validation Client Rate: Exchange rate must be greater than 0
  ///
  /// In en, this message translates to:
  /// **'Exchange rate must be greater than 0'**
  String get validationClientRate;

  /// Cat Food: Food
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get catFood;

  /// Cat Transport: Transport
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get catTransport;

  /// Cat Utilities: Utilities
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get catUtilities;

  /// Cat Entertainment: Entertainment
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get catEntertainment;

  /// Cat Shopping: Shopping
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get catShopping;

  /// Cat Health: Health
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get catHealth;

  /// Cat Education: Education
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get catEducation;

  /// Cat Salary: Salary
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get catSalary;

  /// Cat Freelance: Freelance
  ///
  /// In en, this message translates to:
  /// **'Freelance'**
  String get catFreelance;

  /// Cat Business: Business
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get catBusiness;

  /// Cat Gift: Gift
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get catGift;

  /// Cat Investment: Investment
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get catInvestment;

  /// Cat Other: Other
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get catOther;

  /// Syp Symbol: SYP
  ///
  /// In en, this message translates to:
  /// **'SYP'**
  String get sypSymbol;

  /// Onboarding Skip: Skip
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// Onboarding Next: Next
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// Onboarding Get Started: Get Started
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// Onboarding Slide1 Title: Track Your Daily Money
  ///
  /// In en, this message translates to:
  /// **'Track Your Daily Money'**
  String get onboardingSlide1Title;

  /// Onboarding Slide1 Desc: Log expenses and income in seconds with clear monthly summaries and...
  ///
  /// In en, this message translates to:
  /// **'Log expenses and income in seconds with clear monthly summaries and live cash balances.'**
  String get onboardingSlide1Desc;

  /// Onboarding Slide2 Title: USD ⇄ SYP Made Simple
  ///
  /// In en, this message translates to:
  /// **'USD ⇄ SYP Made Simple'**
  String get onboardingSlide2Title;

  /// Onboarding Slide2 Desc: Store each entry in USD or SYP and switch your combined balance any...
  ///
  /// In en, this message translates to:
  /// **'Store each entry in USD or SYP and switch your combined balance anytime using today’s live exchange rate.'**
  String get onboardingSlide2Desc;

  /// Onboarding Slide3 Title: Your Private Cloud Account
  ///
  /// In en, this message translates to:
  /// **'Your Private Cloud Account'**
  String get onboardingSlide3Title;

  /// Onboarding Slide3 Desc: Create your personal account to stay signed in securely and keep yo...
  ///
  /// In en, this message translates to:
  /// **'Create your personal account to stay signed in securely and keep your financial history private.'**
  String get onboardingSlide3Desc;

  /// Auth Welcome Back: Welcome Back
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get authWelcomeBack;

  /// Auth Login Subtitle: Sign in to access your personal money tracker
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your personal money tracker'**
  String get authLoginSubtitle;

  /// Auth Create Account Title: Create Account
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authCreateAccountTitle;

  /// Auth Register Subtitle: Start tracking your income, spending, and cash wallets
  ///
  /// In en, this message translates to:
  /// **'Start tracking your income, spending, and cash wallets'**
  String get authRegisterSubtitle;

  /// Auth Forgot Title: Reset Password
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get authForgotTitle;

  /// Auth Forgot Subtitle: Enter your email and we will send you a password reset link
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we will send you a password reset link'**
  String get authForgotSubtitle;

  /// Auth Full Name Label: Full Name
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get authFullNameLabel;

  /// Auth Full Name Hint: e.g. Hasan Sawaf
  ///
  /// In en, this message translates to:
  /// **'e.g. Hasan Sawaf'**
  String get authFullNameHint;

  /// Auth Email Label: Email Address
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get authEmailLabel;

  /// Auth Email Hint: name@example.com
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get authEmailHint;

  /// Auth Password Label: Password
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPasswordLabel;

  /// Auth Password Hint: At least 6 characters
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get authPasswordHint;

  /// Auth Confirm Password Label: Confirm Password
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authConfirmPasswordLabel;

  /// Auth Confirm Password Hint: Re-enter your password
  ///
  /// In en, this message translates to:
  /// **'Re-enter your password'**
  String get authConfirmPasswordHint;

  /// Auth Sign In Btn: Sign In
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignInBtn;

  /// Auth Create Account Btn: Create Account
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authCreateAccountBtn;

  /// Auth Forgot Password Link: Forgot password?
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPasswordLink;

  /// Auth Send Reset Link Btn: Send Reset Link
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get authSendResetLinkBtn;

  /// Auth Back To Sign In: Back to Sign In
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get authBackToSignIn;

  /// Auth No Account Prompt: Don’t have an account?
  ///
  /// In en, this message translates to:
  /// **'Don’t have an account?'**
  String get authNoAccountPrompt;

  /// Auth Have Account Prompt: Already have an account?
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authHaveAccountPrompt;

  /// Auth Reset Email Sent: Password reset link sent! Check your inbox.
  ///
  /// In en, this message translates to:
  /// **'Password reset link sent! Check your inbox.'**
  String get authResetEmailSent;

  /// Auth Sign Out Btn: Sign Out
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get authSignOutBtn;

  /// Auth Sign Out Confirm Title: Sign out of your account?
  ///
  /// In en, this message translates to:
  /// **'Sign out of your account?'**
  String get authSignOutConfirmTitle;

  /// Auth Sign Out Confirm Message: You will need to sign in again to access your transactions.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again to access your transactions.'**
  String get authSignOutConfirmMessage;

  /// Auth Signed Out Toast: Signed out successfully
  ///
  /// In en, this message translates to:
  /// **'Signed out successfully'**
  String get authSignedOutToast;

  /// Auth Signed In Welcome: Welcome, {name}!
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}!'**
  String authSignedInWelcome(String name);

  /// Auth Account Title: Account & Preferences
  ///
  /// In en, this message translates to:
  /// **'Account & Preferences'**
  String get authAccountTitle;

  /// Auth Sync Active: Cloud Sync Active
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync Active'**
  String get authSyncActive;

  /// Auth Local Private Mode: Private Device Storage
  ///
  /// In en, this message translates to:
  /// **'Private Device Storage'**
  String get authLocalPrivateMode;

  /// Auth Personal Data Note: Your transactions are stored privately under your account.
  ///
  /// In en, this message translates to:
  /// **'Your transactions are stored privately under your account.'**
  String get authPersonalDataNote;

  /// Auth Appearance Label: Appearance
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get authAppearanceLabel;

  /// Auth Light Mode: Light
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get authLightMode;

  /// Auth Dark Mode: Dark
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get authDarkMode;

  /// Auth Language Label: Language
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get authLanguageLabel;

  /// Auth Language English: English
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get authLanguageEnglish;

  /// Auth Language Arabic: العربية
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get authLanguageArabic;

  /// Auth Display Currency Label: Display Currency
  ///
  /// In en, this message translates to:
  /// **'Display Currency'**
  String get authDisplayCurrencyLabel;

  /// Auth Validation Name Required: Please enter your name
  ///
  /// In en, this message translates to:
  /// **'Please enter your name'**
  String get authValidationNameRequired;

  /// Auth Validation Email Invalid: Please enter a valid email address
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get authValidationEmailInvalid;

  /// Auth Validation Password Short: Password must be at least 6 characters
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get authValidationPasswordShort;

  /// Auth Validation Password Mismatch: Passwords do not match
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get authValidationPasswordMismatch;

  /// Auth Err Invalid Email: That email address doesn’t look valid.
  ///
  /// In en, this message translates to:
  /// **'That email address doesn’t look valid.'**
  String get authErrInvalidEmail;

  /// Auth Err Wrong Credentials: Incorrect email or password. Please try again.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password. Please try again.'**
  String get authErrWrongCredentials;

  /// Auth Err Email In Use: An account with this email already exists.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get authErrEmailInUse;

  /// Auth Err Weak Password: Please choose a stronger password (at least 6 characters).
  ///
  /// In en, this message translates to:
  /// **'Please choose a stronger password (at least 6 characters).'**
  String get authErrWeakPassword;

  /// Auth Err User Disabled: This account has been disabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled.'**
  String get authErrUserDisabled;

  /// Auth Err Too Many Requests: Too many attempts. Please wait a moment and try again.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get authErrTooManyRequests;

  /// Auth Err Network: No internet connection. Check your network and try again.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get authErrNetwork;

  /// Auth Err Service Unavailable: Email sign-in is not enabled yet on your cloud project.
  ///
  /// In en, this message translates to:
  /// **'Email sign-in is not enabled yet on your cloud project.'**
  String get authErrServiceUnavailable;

  /// Auth Err Generic: Something went wrong. Please try again.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get authErrGeneric;

  /// Exchange Rate Sheet Title: Exchange Rate & Currency
  ///
  /// In en, this message translates to:
  /// **'Exchange Rate & Currency'**
  String get exchangeRateSheetTitle;

  /// Exchange Rate Helper: Current rate used for live USD ⇄ SYP display and conversions.
  ///
  /// In en, this message translates to:
  /// **'Current rate used for live USD ⇄ SYP display and conversions.'**
  String get exchangeRateHelper;

  /// Save Rate Btn: Apply Rate
  ///
  /// In en, this message translates to:
  /// **'Apply Rate'**
  String get saveRateBtn;

  /// Pick Date Btn: Pick Date
  ///
  /// In en, this message translates to:
  /// **'Pick Date'**
  String get pickDateBtn;

  /// Edit Rate Tap Hint: Edit rate
  ///
  /// In en, this message translates to:
  /// **'Edit rate'**
  String get editRateTapHint;

  /// Select Month Title: Select Month
  ///
  /// In en, this message translates to:
  /// **'Select Month'**
  String get selectMonthTitle;

  /// Active Filters Count: {count} active
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String activeFiltersCount(int count);

  /// Apply Filters Btn: Apply Filters
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get applyFiltersBtn;

  /// Transaction Details Title: Transaction Details
  ///
  /// In en, this message translates to:
  /// **'Transaction Details'**
  String get transactionDetailsTitle;

  /// Date Group Today: Today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateGroupToday;

  /// Date Group Yesterday: Yesterday
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateGroupYesterday;

  /// Greeting Hi: Hi, {name}
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String greetingHi(String name);

  /// Nav Overview Short: Overview
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverviewShort;

  /// Nav Add Short: Add
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get navAddShort;

  /// Nav History Short: History
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistoryShort;

  /// Show Password Tooltip: Show password
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPasswordTooltip;

  /// Hide Password Tooltip: Hide password
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePasswordTooltip;

  /// Clear Field Tooltip: Clear
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearFieldTooltip;

  /// Entries Count Label: {count} entries
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String entriesCountLabel(int count);

  /// No Notes Label: No notes added
  ///
  /// In en, this message translates to:
  /// **'No notes added'**
  String get noNotesLabel;

  /// Auth Or Divider: or
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authOrDivider;

  /// Auth Continue With Google: Continue with Google
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// Auth Err Google Canceled: Google sign-in was canceled.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in was canceled.'**
  String get authErrGoogleCanceled;

  /// Auth Err Google Not Configured: Google sign-in is not configured yet. Please enable it in your clou...
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is not configured yet. Please enable it in your cloud project.'**
  String get authErrGoogleNotConfigured;

  /// Nav Profile Short: Profile
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfileShort;

  /// Nav Profile: Profile
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// Profile Quick Rate Title: Daily Exchange Rate
  ///
  /// In en, this message translates to:
  /// **'Daily Exchange Rate'**
  String get profileQuickRateTitle;

  /// Filters Period Label: Period
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get filtersPeriodLabel;

  /// Filters Custom Dates: Custom dates
  ///
  /// In en, this message translates to:
  /// **'Custom dates'**
  String get filtersCustomDates;

  /// Filter Quick All: All
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterQuickAll;

  /// Filter Quick Week: Week
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get filterQuickWeek;

  /// Filter Quick Month: Month
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get filterQuickMonth;

  /// Sort Newest Short: Newest
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortNewestShort;

  /// Sort Oldest Short: Oldest
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get sortOldestShort;

  /// Sort Highest Short: Highest
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get sortHighestShort;

  /// Sort Lowest Short: Lowest
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get sortLowestShort;

  /// Search Simple Placeholder: Search transactions...
  ///
  /// In en, this message translates to:
  /// **'Search transactions...'**
  String get searchSimplePlaceholder;

  /// Current Usd Balance Label: Current USD
  ///
  /// In en, this message translates to:
  /// **'Current USD'**
  String get currentUsdBalanceLabel;

  /// Current Syp Balance Label: Current SYP
  ///
  /// In en, this message translates to:
  /// **'Current SYP'**
  String get currentSypBalanceLabel;

  /// Converted At Rate Hint: Combined at 1$ = {rate} SYP
  ///
  /// In en, this message translates to:
  /// **'Combined at 1\$ = {rate} SYP'**
  String convertedAtRateHint(String rate);

  /// Tap Chart Hint: Tap any bar or slice for details
  ///
  /// In en, this message translates to:
  /// **'Tap any bar or slice for details'**
  String get tapChartHint;

  /// Day Short Label: Day {day}
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String dayShortLabel(int day);

  /// Top Spending Title: Top Spending
  ///
  /// In en, this message translates to:
  /// **'Top Spending'**
  String get topSpendingTitle;

  /// Income Sources Title: Income Sources
  ///
  /// In en, this message translates to:
  /// **'Income Sources'**
  String get incomeSourcesTitle;

  /// Delete Transaction Title: Delete this entry?
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get deleteTransactionTitle;

  /// Delete Transaction Message: This transaction will be permanently removed from your history and ...
  ///
  /// In en, this message translates to:
  /// **'This transaction will be permanently removed from your history and balances.'**
  String get deleteTransactionMessage;

  /// Delete Conversion Title: Remove this exchange?
  ///
  /// In en, this message translates to:
  /// **'Remove this exchange?'**
  String get deleteConversionTitle;

  /// Delete Conversion Message: The exchanged amount will be returned to your USD balance in hand.
  ///
  /// In en, this message translates to:
  /// **'The exchanged amount will be returned to your USD balance in hand.'**
  String get deleteConversionMessage;

  /// Sync Status Synced: Cloud Sync Active
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync Active'**
  String get syncStatusSynced;

  /// Sync Status Syncing: Syncing changes...
  ///
  /// In en, this message translates to:
  /// **'Syncing changes...'**
  String get syncStatusSyncing;

  /// Sync Status Pending: {count} pending upload
  ///
  /// In en, this message translates to:
  /// **'{count} pending upload'**
  String syncStatusPending(int count);

  /// Sync Status Offline: Offline · Changes saved locally
  ///
  /// In en, this message translates to:
  /// **'Offline · Changes saved locally'**
  String get syncStatusOffline;

  /// Sync Status Offline Pending: Offline · {count} saved locally
  ///
  /// In en, this message translates to:
  /// **'Offline · {count} saved locally'**
  String syncStatusOfflinePending(int count);

  /// Sync Now Btn: Sync Now
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get syncNowBtn;

  /// Auth Sign Out Pending Note: You have {count} offline changes saved privately for this account o...
  ///
  /// In en, this message translates to:
  /// **'You have {count} offline changes saved privately for this account on this device. They will upload automatically the next time you sign in online.'**
  String authSignOutPendingNote(int count);

  /// Navigation title for the dedicated USD to SYP exchange page
  ///
  /// In en, this message translates to:
  /// **'USD Exchange'**
  String get navExchange;

  /// Short bottom navigation bar label for the Exchange tab
  ///
  /// In en, this message translates to:
  /// **'Exchange'**
  String get navExchangeShort;

  /// Friendly subtitle on the Exchange page
  ///
  /// In en, this message translates to:
  /// **'Convert your USD income into SYP cash easily'**
  String get exchangePageSubtitle;

  /// Filter chip showing all USD incomes on the Exchange page
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get exchangeFilterAll;

  /// Filter chip showing USD incomes that still have remaining USD
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get exchangeFilterAvailable;

  /// Filter chip showing USD incomes that are 100% exchanged to SYP
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get exchangeFilterCompleted;

  /// Summary label for total remaining USD available to exchange
  ///
  /// In en, this message translates to:
  /// **'USD Ready to Exchange'**
  String get exchangeReadyUsdLabel;

  /// Summary label for total SYP received from USD exchanges
  ///
  /// In en, this message translates to:
  /// **'Total SYP Received'**
  String get exchangeTotalSypReceivedLabel;

  /// Status badge shown when 100% of a USD income has been exchanged
  ///
  /// In en, this message translates to:
  /// **'Fully exchanged to SYP'**
  String get fullyExchangedBadge;

  /// Notice shown when attempting to exchange a fully exchanged USD income
  ///
  /// In en, this message translates to:
  /// **'All of this amount has already been exchanged to SYP.'**
  String get fullyExchangedNotice;

  /// Empty-state button to navigate to Add Entry for USD income
  ///
  /// In en, this message translates to:
  /// **'Add USD Income'**
  String get addUsdIncomeBtn;

  /// Empty filter state when no USD incomes remain available to exchange
  ///
  /// In en, this message translates to:
  /// **'All your USD incomes have been fully exchanged to SYP.'**
  String get noAvailableExchanges;

  /// Empty filter state when no USD incomes are fully exchanged yet
  ///
  /// In en, this message translates to:
  /// **'No fully exchanged USD incomes yet.'**
  String get noCompletedExchanges;

  /// Label for original USD income amount
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get originalAmountLabel;

  /// Label for exchanged USD amount
  ///
  /// In en, this message translates to:
  /// **'Exchanged'**
  String get exchangedAmountLabel;

  /// Label for remaining USD amount
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remainingAmountLabel;

  /// Section header label for filtering transactions by type (All, Expenses, Income)
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get filterTypeLabel;

  /// Overview period scope segment label for a single month
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get scopeMonth;

  /// Overview period scope segment label for a full calendar year
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get scopeYear;

  /// Overview period scope segment label for all recorded history
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get scopeAllTime;

  /// Tooltip for stepping to the previous calendar year
  ///
  /// In en, this message translates to:
  /// **'Previous year'**
  String get prevYear;

  /// Tooltip for stepping to the next calendar year
  ///
  /// In en, this message translates to:
  /// **'Next year'**
  String get nextYear;

  /// Button label to jump back to the current calendar year
  ///
  /// In en, this message translates to:
  /// **'This Year'**
  String get currentYearBtn;

  /// Bottom sheet title for choosing a calendar year
  ///
  /// In en, this message translates to:
  /// **'Select Year'**
  String get selectYearTitle;

  /// Caption shown when no income exists in the selected year or all-time scope
  ///
  /// In en, this message translates to:
  /// **'No income recorded in this period'**
  String get noIncomeRecordedPeriod;

  /// Empty state shown in breakdown card for year or all-time scope
  ///
  /// In en, this message translates to:
  /// **'No matching records for this period.'**
  String get noBreakdownDataPeriod;

  /// Segment label for redenominated New SYP (Old SYP divided by 100)
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get sypUnitNew;

  /// Segment label for Old SYP currency denomination
  ///
  /// In en, this message translates to:
  /// **'Old'**
  String get sypUnitOld;

  /// Segment label for manual daily exchange rate entry
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get rateModeManual;

  /// Segment label for automatic live exchange rate fetched from API
  ///
  /// In en, this message translates to:
  /// **'Live API'**
  String get rateModeLiveApi;

  /// Segment label for parallel market live exchange rate feed
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get rateSourceMarket;

  /// Segment label for Central Bank official live exchange rate feed
  ///
  /// In en, this message translates to:
  /// **'Central Bank'**
  String get rateSourceCentralBank;

  /// Label for live exchange rate buy price
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get rateBuyLabel;

  /// Label for live exchange rate mid reference price
  ///
  /// In en, this message translates to:
  /// **'Mid'**
  String get rateMidLabel;

  /// Label for live exchange rate sell price
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get rateSellLabel;

  /// Primary button label to apply and activate the live API exchange rate
  ///
  /// In en, this message translates to:
  /// **'Use Live Rate'**
  String get applyLiveRateBtn;

  /// Tooltip for refreshing the live exchange rate
  ///
  /// In en, this message translates to:
  /// **'Refresh live rate'**
  String get refreshRateTooltip;

  /// Caption showing when the live rate was last updated
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String liveRateUpdatedLabel(String time);

  /// Loading label shown while requesting the latest live exchange rate
  ///
  /// In en, this message translates to:
  /// **'Fetching latest USD/SYP rate...'**
  String get liveRateLoadingLabel;

  /// Banner shown when offline while displaying a cached live exchange rate
  ///
  /// In en, this message translates to:
  /// **'Offline — showing last saved live rate.'**
  String get liveRateOfflineCachedHint;

  /// User-friendly error shown when live rate fetch fails
  ///
  /// In en, this message translates to:
  /// **'Could not load live rate. Check your connection and try again.'**
  String get liveRateFetchError;

  /// User-friendly error shown when API rate limit is exceeded
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait a moment and try again.'**
  String get liveRateLimitError;

  /// Action button label to retry loading live exchange rate
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryBtn;

  /// Toast shown after applying and activating live API exchange rate
  ///
  /// In en, this message translates to:
  /// **'Live exchange rate active'**
  String get toastLiveRateActivated;

  /// Tooltip and accessibility label for the global header refresh button
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshAppTooltip;

  /// Toast shown after the global refresh finishes online
  ///
  /// In en, this message translates to:
  /// **'Data refreshed'**
  String get appRefreshedToast;

  /// Toast shown after the global refresh finishes while offline
  ///
  /// In en, this message translates to:
  /// **'Offline — local data refreshed'**
  String get appRefreshedOfflineToast;

  /// Error shown when a Google user attempts Email/Password sign in, sign up, or reset
  ///
  /// In en, this message translates to:
  /// **'This email is registered with Google. Please tap Continue with Google to sign in.'**
  String get authErrUseGoogleInstead;

  /// Error shown when an Email/Password user attempts Google Sign-In
  ///
  /// In en, this message translates to:
  /// **'This account uses Email & Password. Please sign in with your email and password.'**
  String get authErrUseEmailInstead;

  /// Error shown when a permanently deleted user attempts to sign in or re-register
  ///
  /// In en, this message translates to:
  /// **'This account has been permanently deleted and can no longer be used to sign in.'**
  String get authErrAccountDeleted;

  /// Error shown when deleting an account requires recent authentication confirmation
  ///
  /// In en, this message translates to:
  /// **'Please confirm your credentials before permanently deleting your account.'**
  String get authErrRecentLoginRequired;

  /// Button label on Profile page to permanently delete the user account
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get authDeleteAccountBtn;

  /// Confirmation dialog title for permanent account deletion
  ///
  /// In en, this message translates to:
  /// **'Delete Account Permanently?'**
  String get authDeleteAccountConfirmTitle;

  /// Confirmation dialog warning explaining permanent account deletion and lockout
  ///
  /// In en, this message translates to:
  /// **'This will permanently erase all your transactions, exchanges, and account data. You will not be able to sign in again with this email or Google account.'**
  String get authDeleteAccountConfirmMessage;

  /// Label above the DELETE confirmation input field
  ///
  /// In en, this message translates to:
  /// **'Type DELETE in uppercase to confirm'**
  String get authDeleteTypePrompt;

  /// Helper hint when user types lowercase delete instead of DELETE
  ///
  /// In en, this message translates to:
  /// **'Please type DELETE in exact uppercase letters'**
  String get authDeleteUppercaseHint;

  /// Destructive confirm button label in account deletion dialog
  ///
  /// In en, this message translates to:
  /// **'Delete Permanently'**
  String get authDeleteConfirmBtn;

  /// Toast shown after deleting the user account and returning to Sign In
  ///
  /// In en, this message translates to:
  /// **'Account and all data permanently deleted'**
  String get authAccountDeletedToast;

  /// Dialog title asking for current password before permanent account deletion
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authReauthTitle;

  /// Dialog message explaining why current password is requested before deleting account
  ///
  /// In en, this message translates to:
  /// **'For your security, enter your current password to permanently delete your account.'**
  String get authReauthMessage;

  /// Banner shown on Add Expense when total recorded income is zero
  ///
  /// In en, this message translates to:
  /// **'No income recorded yet — add income before adding an expense'**
  String get expenseNoIncomeHint;

  /// Action pill label to switch Add Entry form to Income mode
  ///
  /// In en, this message translates to:
  /// **'Add Income'**
  String get expenseSwitchToIncomeBtn;

  /// Caption showing remaining spendable balance on Add/Edit Expense
  ///
  /// In en, this message translates to:
  /// **'Available balance: {amount}'**
  String expenseAvailableLabel(String amount);

  /// Banner shown when all recorded income has been spent
  ///
  /// In en, this message translates to:
  /// **'Available balance is 0 — add income to record more expenses'**
  String get expenseFullySpentHint;

  /// Validation error when adding an expense with no recorded income
  ///
  /// In en, this message translates to:
  /// **'You cannot add an expense without recorded income.'**
  String get validationNoIncomeForExpense;

  /// Validation error when expense exceeds remaining available balance
  ///
  /// In en, this message translates to:
  /// **'Expense exceeds your available balance. Max allowed: {maxUsd} ({maxSyp}).'**
  String validationExpenseExceedsBalance(String maxUsd, String maxSyp);

  /// Validation error when editing an income lower would make net balance negative
  ///
  /// In en, this message translates to:
  /// **'Cannot reduce this income below your existing expenses.'**
  String get validationIncomeReduceBlocked;

  /// Error shown when deleting an income would make net balance negative
  ///
  /// In en, this message translates to:
  /// **'Cannot delete this income because existing expenses depend on it.'**
  String get validationIncomeDeleteBlocked;

  /// Validation error when expense title is empty
  ///
  /// In en, this message translates to:
  /// **'Please enter a title for this expense.'**
  String get validationExpenseTitleRequired;

  /// Validation error when amount is less than or equal to 0
  ///
  /// In en, this message translates to:
  /// **'Please enter an amount greater than 0.'**
  String get validationAmountPositive;

  /// Validation error when notes exceed 500 characters
  ///
  /// In en, this message translates to:
  /// **'Notes cannot exceed 500 characters.'**
  String get validationNotesTooLong;

  /// Short label displayed before the application semantic version number in footers
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get appVersionLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
