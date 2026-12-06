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

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'ExpenseTracker'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Income, real spending, and USD ⇄ SYP exchange tracking'**
  String get appSubtitle;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview & Charts'**
  String get navOverview;

  /// No description provided for @navAdd.
  ///
  /// In en, this message translates to:
  /// **'Add Entry'**
  String get navAdd;

  /// No description provided for @navTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get navTransactions;

  /// No description provided for @todayRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Today’s Rate'**
  String get todayRateLabel;

  /// No description provided for @rateUnitPrefix.
  ///
  /// In en, this message translates to:
  /// **'1 \$ ='**
  String get rateUnitPrefix;

  /// No description provided for @rateUnitSuffix.
  ///
  /// In en, this message translates to:
  /// **'SYP'**
  String get rateUnitSuffix;

  /// No description provided for @displayModeLabel.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get displayModeLabel;

  /// No description provided for @viewBoth.
  ///
  /// In en, this message translates to:
  /// **'USD + SYP'**
  String get viewBoth;

  /// No description provided for @viewUSD.
  ///
  /// In en, this message translates to:
  /// **'USD (\$)'**
  String get viewUSD;

  /// No description provided for @viewSYP.
  ///
  /// In en, this message translates to:
  /// **'SYP (ل.س)'**
  String get viewSYP;

  /// No description provided for @toggleThemeAria.
  ///
  /// In en, this message translates to:
  /// **'Toggle dark or light theme'**
  String get toggleThemeAria;

  /// No description provided for @toggleLangAria.
  ///
  /// In en, this message translates to:
  /// **'Switch language between English and Arabic'**
  String get toggleLangAria;

  /// No description provided for @increaseRateAria.
  ///
  /// In en, this message translates to:
  /// **'Increase exchange rate by 500'**
  String get increaseRateAria;

  /// No description provided for @decreaseRateAria.
  ///
  /// In en, this message translates to:
  /// **'Decrease exchange rate by 500'**
  String get decreaseRateAria;

  /// No description provided for @usdBtn.
  ///
  /// In en, this message translates to:
  /// **'USD (\$)'**
  String get usdBtn;

  /// No description provided for @sypBtn.
  ///
  /// In en, this message translates to:
  /// **'SYP'**
  String get sypBtn;

  /// No description provided for @apiChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get apiChecking;

  /// No description provided for @apiOnline.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get apiOnline;

  /// No description provided for @apiOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get apiOffline;

  /// No description provided for @monthlyOverview.
  ///
  /// In en, this message translates to:
  /// **'Monthly Overview'**
  String get monthlyOverview;

  /// No description provided for @prevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get prevMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @currentMonthBtn.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get currentMonthBtn;

  /// No description provided for @quickAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get quickAddExpense;

  /// No description provided for @quickAddIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get quickAddIncome;

  /// No description provided for @totalIncome.
  ///
  /// In en, this message translates to:
  /// **'Total Income'**
  String get totalIncome;

  /// No description provided for @totalSpent.
  ///
  /// In en, this message translates to:
  /// **'Total Spent'**
  String get totalSpent;

  /// No description provided for @netBalance.
  ///
  /// In en, this message translates to:
  /// **'Net Balance'**
  String get netBalance;

  /// No description provided for @walletsLabel.
  ///
  /// In en, this message translates to:
  /// **'Cash Wallets'**
  String get walletsLabel;

  /// No description provided for @usdWalletLabel.
  ///
  /// In en, this message translates to:
  /// **'USD Cash:'**
  String get usdWalletLabel;

  /// No description provided for @sypWalletLabel.
  ///
  /// In en, this message translates to:
  /// **'SYP Cash:'**
  String get sypWalletLabel;

  /// No description provided for @incomeVsSpentHint.
  ///
  /// In en, this message translates to:
  /// **'Spent {pct}% of income'**
  String incomeVsSpentHint(String pct);

  /// No description provided for @noIncomeRecorded.
  ///
  /// In en, this message translates to:
  /// **'No income recorded this month'**
  String get noIncomeRecorded;

  /// No description provided for @cashFlowTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash Flow'**
  String get cashFlowTitle;

  /// No description provided for @flowDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily (This Month)'**
  String get flowDaily;

  /// No description provided for @flowMonthly.
  ///
  /// In en, this message translates to:
  /// **'6-Month Trend'**
  String get flowMonthly;

  /// No description provided for @flowIncomeLegend.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get flowIncomeLegend;

  /// No description provided for @flowSpentLegend.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get flowSpentLegend;

  /// No description provided for @flowNetLabel.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get flowNetLabel;

  /// No description provided for @noChartData.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period yet.'**
  String get noChartData;

  /// No description provided for @categoryFlowTitle.
  ///
  /// In en, this message translates to:
  /// **'Category Flow'**
  String get categoryFlowTitle;

  /// No description provided for @breakdownExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get breakdownExpenses;

  /// No description provided for @breakdownIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get breakdownIncome;

  /// No description provided for @noBreakdownData.
  ///
  /// In en, this message translates to:
  /// **'No matching records for this month.'**
  String get noBreakdownData;

  /// No description provided for @usdConversionsTitle.
  ///
  /// In en, this message translates to:
  /// **'USD Income Exchanges (USD → SYP)'**
  String get usdConversionsTitle;

  /// No description provided for @noUsdIncomes.
  ///
  /// In en, this message translates to:
  /// **'No USD income entries for this month.'**
  String get noUsdIncomes;

  /// No description provided for @convertedSummary.
  ///
  /// In en, this message translates to:
  /// **'Exchanged {converted} / {total} → {syp}'**
  String convertedSummary(String converted, String total, String syp);

  /// No description provided for @remainingUsdLabel.
  ///
  /// In en, this message translates to:
  /// **'Remaining in USD: {remaining}'**
  String remainingUsdLabel(String remaining);

  /// No description provided for @convertActionBtn.
  ///
  /// In en, this message translates to:
  /// **'Exchange \$ → SYP'**
  String get convertActionBtn;

  /// No description provided for @convertModalTitle.
  ///
  /// In en, this message translates to:
  /// **'Exchange USD Income to SYP'**
  String get convertModalTitle;

  /// No description provided for @convertAvailableLabel.
  ///
  /// In en, this message translates to:
  /// **'Available in USD:'**
  String get convertAvailableLabel;

  /// No description provided for @convertUsdAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Exchanged USD (\$)'**
  String get convertUsdAmountLabel;

  /// No description provided for @convertRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Exchange Rate (1\$ = SYP)'**
  String get convertRateLabel;

  /// No description provided for @convertDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Exchange Date'**
  String get convertDateLabel;

  /// No description provided for @convertNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get convertNotesLabel;

  /// No description provided for @convertNotesPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. Exchange office'**
  String get convertNotesPlaceholder;

  /// No description provided for @convertReceivePreview.
  ///
  /// In en, this message translates to:
  /// **'You receive: {syp}'**
  String convertReceivePreview(String syp);

  /// No description provided for @convertSubmitBtn.
  ///
  /// In en, this message translates to:
  /// **'Record Exchange'**
  String get convertSubmitBtn;

  /// No description provided for @convertHistoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Recorded Exchanges'**
  String get convertHistoryLabel;

  /// No description provided for @convertAllBtn.
  ///
  /// In en, this message translates to:
  /// **'All Remaining'**
  String get convertAllBtn;

  /// No description provided for @removeConversionAria.
  ///
  /// In en, this message translates to:
  /// **'Remove exchange'**
  String get removeConversionAria;

  /// No description provided for @toastConverted.
  ///
  /// In en, this message translates to:
  /// **'USD → SYP exchange recorded'**
  String get toastConverted;

  /// No description provided for @toastConversionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Exchange removed'**
  String get toastConversionDeleted;

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add Transaction'**
  String get addTransaction;

  /// No description provided for @addPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record a daily expense or new income in USD or SYP'**
  String get addPageSubtitle;

  /// No description provided for @recentAdditionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Entries'**
  String get recentAdditionsTitle;

  /// No description provided for @viewAllTransactionsBtn.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAllTransactionsBtn;

  /// No description provided for @todayBtn.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayBtn;

  /// No description provided for @yesterdayBtn.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterdayBtn;

  /// No description provided for @typeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get typeExpense;

  /// No description provided for @typeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get typeIncome;

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// No description provided for @titlePlaceholderExpense.
  ///
  /// In en, this message translates to:
  /// **'e.g. Groceries, Taxi, Internet'**
  String get titlePlaceholderExpense;

  /// No description provided for @titlePlaceholderIncome.
  ///
  /// In en, this message translates to:
  /// **'e.g. Monthly Salary, Freelance Project'**
  String get titlePlaceholderIncome;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// No description provided for @currencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// No description provided for @exchangeRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Rate (1\$ = SYP)'**
  String get exchangeRateLabel;

  /// No description provided for @equivalentPrefix.
  ///
  /// In en, this message translates to:
  /// **'Equivalent:'**
  String get equivalentPrefix;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @notesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesLabel;

  /// No description provided for @optionalTag.
  ///
  /// In en, this message translates to:
  /// **'(optional)'**
  String get optionalTag;

  /// No description provided for @notesPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Add any details...'**
  String get notesPlaceholder;

  /// No description provided for @saveExpenseBtn.
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get saveExpenseBtn;

  /// No description provided for @saveIncomeBtn.
  ///
  /// In en, this message translates to:
  /// **'Add Income'**
  String get saveIncomeBtn;

  /// No description provided for @initialConvertToggle.
  ///
  /// In en, this message translates to:
  /// **'Did you exchange part of this USD income to SYP?'**
  String get initialConvertToggle;

  /// No description provided for @initialConvertAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Exchanged USD (\$)'**
  String get initialConvertAmountLabel;

  /// No description provided for @initialConvertRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Exchange Rate (1\$ = SYP)'**
  String get initialConvertRateLabel;

  /// No description provided for @initialConvertSummary.
  ///
  /// In en, this message translates to:
  /// **'In hand: {rem} USD + {syp} (exchanged {usd})'**
  String initialConvertSummary(String usd, String syp, String rem);

  /// No description provided for @useAppRateChip.
  ///
  /// In en, this message translates to:
  /// **'Use app rate ({rate})'**
  String useAppRateChip(String rate);

  /// No description provided for @historyHeading.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get historyHeading;

  /// No description provided for @searchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search title or notes...'**
  String get searchPlaceholder;

  /// No description provided for @searchAria.
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get searchAria;

  /// No description provided for @filtersBtn.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filtersBtn;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get filterExpenses;

  /// No description provided for @filterIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get filterIncome;

  /// No description provided for @presetAll.
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get presetAll;

  /// No description provided for @presetToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get presetToday;

  /// No description provided for @presetWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get presetWeek;

  /// No description provided for @presetMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get presetMonth;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All Categories'**
  String get allCategories;

  /// No description provided for @multiCategoriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} categories'**
  String multiCategoriesCount(int count);

  /// No description provided for @allCurrencies.
  ///
  /// In en, this message translates to:
  /// **'All Currencies'**
  String get allCurrencies;

  /// No description provided for @fromDate.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromDate;

  /// No description provided for @toDate.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toDate;

  /// No description provided for @minUsd.
  ///
  /// In en, this message translates to:
  /// **'Min \$'**
  String get minUsd;

  /// No description provided for @maxUsd.
  ///
  /// In en, this message translates to:
  /// **'Max \$'**
  String get maxUsd;

  /// No description provided for @sortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortLabel;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest First'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest First'**
  String get sortOldest;

  /// No description provided for @sortHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest Amount (\$)'**
  String get sortHighest;

  /// No description provided for @sortLowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest Amount (\$)'**
  String get sortLowest;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetFilters;

  /// No description provided for @filteredIncome.
  ///
  /// In en, this message translates to:
  /// **'Income:'**
  String get filteredIncome;

  /// No description provided for @filteredSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent:'**
  String get filteredSpent;

  /// No description provided for @filteredNet.
  ///
  /// In en, this message translates to:
  /// **'Net:'**
  String get filteredNet;

  /// No description provided for @loadingText.
  ///
  /// In en, this message translates to:
  /// **'Loading transactions...'**
  String get loadingText;

  /// No description provided for @emptyExpenses.
  ///
  /// In en, this message translates to:
  /// **'No transactions match your filters. Try adjusting filters or add one.'**
  String get emptyExpenses;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit Transaction'**
  String get editTransaction;

  /// No description provided for @closeModal.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeModal;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @editBtn.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editBtn;

  /// No description provided for @deleteBtn.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteBtn;

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this transaction?'**
  String get confirmDelete;

  /// No description provided for @confirmDeleteConversion.
  ///
  /// In en, this message translates to:
  /// **'Remove this conversion record?'**
  String get confirmDeleteConversion;

  /// No description provided for @rateTag.
  ///
  /// In en, this message translates to:
  /// **'1\$ = {rate} SYP'**
  String rateTag(String rate);

  /// No description provided for @toastAdded.
  ///
  /// In en, this message translates to:
  /// **'Transaction added successfully'**
  String get toastAdded;

  /// No description provided for @toastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Transaction updated successfully'**
  String get toastUpdated;

  /// No description provided for @toastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get toastDeleted;

  /// No description provided for @toastRateUpdated.
  ///
  /// In en, this message translates to:
  /// **'Exchange rate updated'**
  String get toastRateUpdated;

  /// No description provided for @validationClientAmount.
  ///
  /// In en, this message translates to:
  /// **'Please enter an amount greater than 0'**
  String get validationClientAmount;

  /// No description provided for @validationClientTitle.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title'**
  String get validationClientTitle;

  /// No description provided for @validationClientRate.
  ///
  /// In en, this message translates to:
  /// **'Exchange rate must be greater than 0'**
  String get validationClientRate;

  /// No description provided for @catFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get catFood;

  /// No description provided for @catTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get catTransport;

  /// No description provided for @catUtilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get catUtilities;

  /// No description provided for @catEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get catEntertainment;

  /// No description provided for @catShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get catShopping;

  /// No description provided for @catHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get catHealth;

  /// No description provided for @catEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get catEducation;

  /// No description provided for @catSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get catSalary;

  /// No description provided for @catFreelance.
  ///
  /// In en, this message translates to:
  /// **'Freelance'**
  String get catFreelance;

  /// No description provided for @catBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get catBusiness;

  /// No description provided for @catGift.
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get catGift;

  /// No description provided for @catInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get catInvestment;

  /// No description provided for @catOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get catOther;

  /// No description provided for @sypSymbol.
  ///
  /// In en, this message translates to:
  /// **'SYP'**
  String get sypSymbol;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingSlide1Title.
  ///
  /// In en, this message translates to:
  /// **'Track Your Daily Money'**
  String get onboardingSlide1Title;

  /// No description provided for @onboardingSlide1Desc.
  ///
  /// In en, this message translates to:
  /// **'Log expenses and income in seconds with clear monthly summaries and live cash balances.'**
  String get onboardingSlide1Desc;

  /// No description provided for @onboardingSlide2Title.
  ///
  /// In en, this message translates to:
  /// **'USD ⇄ SYP Made Simple'**
  String get onboardingSlide2Title;

  /// No description provided for @onboardingSlide2Desc.
  ///
  /// In en, this message translates to:
  /// **'Store each entry in USD or SYP and switch your combined balance anytime using today’s live exchange rate.'**
  String get onboardingSlide2Desc;

  /// No description provided for @onboardingSlide3Title.
  ///
  /// In en, this message translates to:
  /// **'Your Private Cloud Account'**
  String get onboardingSlide3Title;

  /// No description provided for @onboardingSlide3Desc.
  ///
  /// In en, this message translates to:
  /// **'Create your personal account to stay signed in securely and keep your financial history private.'**
  String get onboardingSlide3Desc;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get authWelcomeBack;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your personal money tracker'**
  String get authLoginSubtitle;

  /// No description provided for @authCreateAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authCreateAccountTitle;

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start tracking your income, spending, and cash wallets'**
  String get authRegisterSubtitle;

  /// No description provided for @authForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get authForgotTitle;

  /// No description provided for @authForgotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we will send you a password reset link'**
  String get authForgotSubtitle;

  /// No description provided for @authFullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get authFullNameLabel;

  /// No description provided for @authFullNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Hasan Sawaf'**
  String get authFullNameHint;

  /// No description provided for @authEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get authEmailLabel;

  /// No description provided for @authEmailHint.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get authEmailHint;

  /// No description provided for @authPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPasswordLabel;

  /// No description provided for @authPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get authPasswordHint;

  /// No description provided for @authConfirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authConfirmPasswordLabel;

  /// No description provided for @authConfirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Re-enter your password'**
  String get authConfirmPasswordHint;

  /// No description provided for @authSignInBtn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignInBtn;

  /// No description provided for @authCreateAccountBtn.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authCreateAccountBtn;

  /// No description provided for @authForgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPasswordLink;

  /// No description provided for @authSendResetLinkBtn.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get authSendResetLinkBtn;

  /// No description provided for @authBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get authBackToSignIn;

  /// No description provided for @authNoAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Don’t have an account?'**
  String get authNoAccountPrompt;

  /// No description provided for @authHaveAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authHaveAccountPrompt;

  /// No description provided for @authResetEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset link sent! Check your inbox.'**
  String get authResetEmailSent;

  /// No description provided for @authSignOutBtn.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get authSignOutBtn;

  /// No description provided for @authSignOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of your account?'**
  String get authSignOutConfirmTitle;

  /// No description provided for @authSignOutConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again to access your transactions.'**
  String get authSignOutConfirmMessage;

  /// No description provided for @authSignedOutToast.
  ///
  /// In en, this message translates to:
  /// **'Signed out successfully'**
  String get authSignedOutToast;

  /// No description provided for @authSignedInWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}!'**
  String authSignedInWelcome(String name);

  /// No description provided for @authAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account & Preferences'**
  String get authAccountTitle;

  /// No description provided for @authSyncActive.
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync Active'**
  String get authSyncActive;

  /// No description provided for @authLocalPrivateMode.
  ///
  /// In en, this message translates to:
  /// **'Private Device Storage'**
  String get authLocalPrivateMode;

  /// No description provided for @authPersonalDataNote.
  ///
  /// In en, this message translates to:
  /// **'Your transactions are stored privately under your account.'**
  String get authPersonalDataNote;

  /// No description provided for @authAppearanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get authAppearanceLabel;

  /// No description provided for @authLightMode.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get authLightMode;

  /// No description provided for @authDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get authDarkMode;

  /// No description provided for @authLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get authLanguageLabel;

  /// No description provided for @authLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get authLanguageEnglish;

  /// No description provided for @authLanguageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get authLanguageArabic;

  /// No description provided for @authDisplayCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Display Currency'**
  String get authDisplayCurrencyLabel;

  /// No description provided for @authValidationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name'**
  String get authValidationNameRequired;

  /// No description provided for @authValidationEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get authValidationEmailInvalid;

  /// No description provided for @authValidationPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get authValidationPasswordShort;

  /// No description provided for @authValidationPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get authValidationPasswordMismatch;

  /// No description provided for @authErrInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'That email address doesn’t look valid.'**
  String get authErrInvalidEmail;

  /// No description provided for @authErrWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password. Please try again.'**
  String get authErrWrongCredentials;

  /// No description provided for @authErrEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get authErrEmailInUse;

  /// No description provided for @authErrWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Please choose a stronger password (at least 6 characters).'**
  String get authErrWeakPassword;

  /// No description provided for @authErrUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled.'**
  String get authErrUserDisabled;

  /// No description provided for @authErrTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get authErrTooManyRequests;

  /// No description provided for @authErrNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network and try again.'**
  String get authErrNetwork;

  /// No description provided for @authErrServiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Email sign-in is not enabled yet on your cloud project.'**
  String get authErrServiceUnavailable;

  /// No description provided for @authErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get authErrGeneric;

  /// No description provided for @exchangeRateSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Exchange Rate & Currency'**
  String get exchangeRateSheetTitle;

  /// No description provided for @exchangeRateHelper.
  ///
  /// In en, this message translates to:
  /// **'Current rate used for live USD ⇄ SYP display and conversions.'**
  String get exchangeRateHelper;

  /// No description provided for @saveRateBtn.
  ///
  /// In en, this message translates to:
  /// **'Apply Rate'**
  String get saveRateBtn;

  /// No description provided for @pickDateBtn.
  ///
  /// In en, this message translates to:
  /// **'Pick Date'**
  String get pickDateBtn;

  /// No description provided for @editRateTapHint.
  ///
  /// In en, this message translates to:
  /// **'Edit rate'**
  String get editRateTapHint;

  /// No description provided for @selectMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Month'**
  String get selectMonthTitle;

  /// No description provided for @activeFiltersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String activeFiltersCount(int count);

  /// No description provided for @applyFiltersBtn.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get applyFiltersBtn;

  /// No description provided for @transactionDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Transaction Details'**
  String get transactionDetailsTitle;

  /// No description provided for @dateGroupToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateGroupToday;

  /// No description provided for @dateGroupYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateGroupYesterday;

  /// No description provided for @greetingHi.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String greetingHi(String name);

  /// No description provided for @navOverviewShort.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverviewShort;

  /// No description provided for @navAddShort.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get navAddShort;

  /// No description provided for @navHistoryShort.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistoryShort;

  /// No description provided for @showPasswordTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPasswordTooltip;

  /// No description provided for @hidePasswordTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePasswordTooltip;

  /// No description provided for @clearFieldTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearFieldTooltip;

  /// No description provided for @entriesCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String entriesCountLabel(int count);

  /// No description provided for @noNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'No notes added'**
  String get noNotesLabel;

  /// No description provided for @authOrDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authOrDivider;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authErrGoogleCanceled.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in was canceled.'**
  String get authErrGoogleCanceled;

  /// No description provided for @authErrGoogleNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is not configured yet. Please enable it in your cloud project.'**
  String get authErrGoogleNotConfigured;

  /// No description provided for @navProfileShort.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfileShort;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @profileQuickRateTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Exchange Rate'**
  String get profileQuickRateTitle;

  /// No description provided for @filtersPeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get filtersPeriodLabel;

  /// No description provided for @filtersCustomDates.
  ///
  /// In en, this message translates to:
  /// **'Custom dates'**
  String get filtersCustomDates;

  /// No description provided for @filterQuickAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterQuickAll;

  /// No description provided for @filterQuickWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get filterQuickWeek;

  /// No description provided for @filterQuickMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get filterQuickMonth;

  /// No description provided for @sortNewestShort.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortNewestShort;

  /// No description provided for @sortOldestShort.
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get sortOldestShort;

  /// No description provided for @sortHighestShort.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get sortHighestShort;

  /// No description provided for @sortLowestShort.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get sortLowestShort;

  /// No description provided for @searchSimplePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search transactions...'**
  String get searchSimplePlaceholder;

  /// No description provided for @currentUsdBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Current USD'**
  String get currentUsdBalanceLabel;

  /// No description provided for @currentSypBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Current SYP'**
  String get currentSypBalanceLabel;

  /// No description provided for @convertedAtRateHint.
  ///
  /// In en, this message translates to:
  /// **'Combined at 1\$ = {rate} SYP'**
  String convertedAtRateHint(String rate);

  /// No description provided for @tapChartHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any bar or slice for details'**
  String get tapChartHint;

  /// No description provided for @dayShortLabel.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String dayShortLabel(int day);

  /// No description provided for @topSpendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Top Spending'**
  String get topSpendingTitle;

  /// No description provided for @incomeSourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Income Sources'**
  String get incomeSourcesTitle;

  /// No description provided for @deleteTransactionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get deleteTransactionTitle;

  /// No description provided for @deleteTransactionMessage.
  ///
  /// In en, this message translates to:
  /// **'This transaction will be permanently removed from your history and balances.'**
  String get deleteTransactionMessage;

  /// No description provided for @deleteConversionTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this exchange?'**
  String get deleteConversionTitle;

  /// No description provided for @deleteConversionMessage.
  ///
  /// In en, this message translates to:
  /// **'The exchanged amount will be returned to your USD balance in hand.'**
  String get deleteConversionMessage;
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
