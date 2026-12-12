// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ExpenseTracker';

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
  String get usdConversionsTitle => 'USD Income Exchanges (USD → SYP)';

  @override
  String get noUsdIncomes => 'No USD income entries for this month.';

  @override
  String convertedSummary(String converted, String total, String syp) {
    return 'Exchanged $converted / $total → $syp';
  }

  @override
  String remainingUsdLabel(String remaining) {
    return 'Remaining in USD: $remaining';
  }

  @override
  String get convertActionBtn => 'Exchange \$ → SYP';

  @override
  String get convertModalTitle => 'Exchange USD Income to SYP';

  @override
  String get convertAvailableLabel => 'Available in USD:';

  @override
  String get convertUsdAmountLabel => 'Exchanged USD (\$)';

  @override
  String get convertRateLabel => 'Exchange Rate (1\$ = SYP)';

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
  String get convertSubmitBtn => 'Record Exchange';

  @override
  String get convertHistoryLabel => 'Recorded Exchanges';

  @override
  String get convertAllBtn => 'All Remaining';

  @override
  String get removeConversionAria => 'Remove exchange';

  @override
  String get toastConverted => 'Exchanged successfully';

  @override
  String get toastConversionDeleted => 'Exchange removed';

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
  String get exchangeRateLabel => 'Current Rate (1\$ = SYP)';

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
  String get initialConvertAmountLabel => 'Exchanged USD (\$)';

  @override
  String get initialConvertRateLabel => 'Exchange Rate (1\$ = SYP)';

  @override
  String initialConvertSummary(String usd, String syp, String rem) {
    return 'In hand: $rem USD + $syp (exchanged $usd)';
  }

  @override
  String useAppRateChip(String rate) {
    return 'Use app rate ($rate)';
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
  String get toastRateUpdated => 'Exchange rate updated';

  @override
  String get validationClientAmount => 'Please enter an amount greater than 0';

  @override
  String get validationClientTitle => 'Please enter a title';

  @override
  String get validationClientRate => 'Exchange rate must be greater than 0';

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

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String get onboardingSlide1Title => 'Track Your Daily Money';

  @override
  String get onboardingSlide1Desc =>
      'Log expenses and income in seconds with clear monthly summaries and live cash balances.';

  @override
  String get onboardingSlide2Title => 'USD ⇄ SYP Made Simple';

  @override
  String get onboardingSlide2Desc =>
      'Store each entry in USD or SYP and switch your combined balance anytime using today’s live exchange rate.';

  @override
  String get onboardingSlide3Title => 'Your Private Cloud Account';

  @override
  String get onboardingSlide3Desc =>
      'Create your personal account to stay signed in securely and keep your financial history private.';

  @override
  String get authWelcomeBack => 'Welcome Back';

  @override
  String get authLoginSubtitle =>
      'Sign in to access your personal money tracker';

  @override
  String get authCreateAccountTitle => 'Create Account';

  @override
  String get authRegisterSubtitle =>
      'Start tracking your income, spending, and cash wallets';

  @override
  String get authForgotTitle => 'Reset Password';

  @override
  String get authForgotSubtitle =>
      'Enter your email and we will send you a password reset link';

  @override
  String get authFullNameLabel => 'Full Name';

  @override
  String get authFullNameHint => 'e.g. Hasan Sawaf';

  @override
  String get authEmailLabel => 'Email Address';

  @override
  String get authEmailHint => 'name@example.com';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authPasswordHint => 'At least 6 characters';

  @override
  String get authConfirmPasswordLabel => 'Confirm Password';

  @override
  String get authConfirmPasswordHint => 'Re-enter your password';

  @override
  String get authSignInBtn => 'Sign In';

  @override
  String get authCreateAccountBtn => 'Create Account';

  @override
  String get authForgotPasswordLink => 'Forgot password?';

  @override
  String get authSendResetLinkBtn => 'Send Reset Link';

  @override
  String get authBackToSignIn => 'Back to Sign In';

  @override
  String get authNoAccountPrompt => 'Don’t have an account?';

  @override
  String get authHaveAccountPrompt => 'Already have an account?';

  @override
  String get authResetEmailSent =>
      'Password reset link sent! Check your inbox.';

  @override
  String get authSignOutBtn => 'Sign Out';

  @override
  String get authSignOutConfirmTitle => 'Sign out of your account?';

  @override
  String get authSignOutConfirmMessage =>
      'You will need to sign in again to access your transactions.';

  @override
  String get authSignedOutToast => 'Signed out successfully';

  @override
  String authSignedInWelcome(String name) {
    return 'Welcome, $name!';
  }

  @override
  String get authAccountTitle => 'Account & Preferences';

  @override
  String get authSyncActive => 'Cloud Sync Active';

  @override
  String get authLocalPrivateMode => 'Private Device Storage';

  @override
  String get authPersonalDataNote =>
      'Your transactions are stored privately under your account.';

  @override
  String get authAppearanceLabel => 'Appearance';

  @override
  String get authLightMode => 'Light';

  @override
  String get authDarkMode => 'Dark';

  @override
  String get authLanguageLabel => 'Language';

  @override
  String get authLanguageEnglish => 'English';

  @override
  String get authLanguageArabic => 'العربية';

  @override
  String get authDisplayCurrencyLabel => 'Display Currency';

  @override
  String get authValidationNameRequired => 'Please enter your name';

  @override
  String get authValidationEmailInvalid => 'Please enter a valid email address';

  @override
  String get authValidationPasswordShort =>
      'Password must be at least 6 characters';

  @override
  String get authValidationPasswordMismatch => 'Passwords do not match';

  @override
  String get authErrInvalidEmail => 'That email address doesn’t look valid.';

  @override
  String get authErrWrongCredentials =>
      'Incorrect email or password. Please try again.';

  @override
  String get authErrEmailInUse => 'An account with this email already exists.';

  @override
  String get authErrWeakPassword =>
      'Please choose a stronger password (at least 6 characters).';

  @override
  String get authErrUserDisabled => 'This account has been disabled.';

  @override
  String get authErrTooManyRequests =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get authErrNetwork =>
      'No internet connection. Check your network and try again.';

  @override
  String get authErrServiceUnavailable =>
      'Email sign-in is not enabled yet on your cloud project.';

  @override
  String get authErrGeneric => 'Something went wrong. Please try again.';

  @override
  String get exchangeRateSheetTitle => 'Exchange Rate & Currency';

  @override
  String get exchangeRateHelper =>
      'Current rate used for live USD ⇄ SYP display and conversions.';

  @override
  String get saveRateBtn => 'Apply Rate';

  @override
  String get pickDateBtn => 'Pick Date';

  @override
  String get editRateTapHint => 'Edit rate';

  @override
  String get selectMonthTitle => 'Select Month';

  @override
  String activeFiltersCount(int count) {
    return '$count active';
  }

  @override
  String get applyFiltersBtn => 'Apply Filters';

  @override
  String get transactionDetailsTitle => 'Transaction Details';

  @override
  String get dateGroupToday => 'Today';

  @override
  String get dateGroupYesterday => 'Yesterday';

  @override
  String greetingHi(String name) {
    return 'Hi, $name';
  }

  @override
  String get navOverviewShort => 'Overview';

  @override
  String get navAddShort => 'Add';

  @override
  String get navHistoryShort => 'History';

  @override
  String get showPasswordTooltip => 'Show password';

  @override
  String get hidePasswordTooltip => 'Hide password';

  @override
  String get clearFieldTooltip => 'Clear';

  @override
  String entriesCountLabel(int count) {
    return '$count entries';
  }

  @override
  String get noNotesLabel => 'No notes added';

  @override
  String get authOrDivider => 'or';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authErrGoogleCanceled => 'Google sign-in was canceled.';

  @override
  String get authErrGoogleNotConfigured =>
      'Google sign-in is not configured yet. Please enable it in your cloud project.';

  @override
  String get navProfileShort => 'Profile';

  @override
  String get navProfile => 'Profile';

  @override
  String get profileQuickRateTitle => 'Daily Exchange Rate';

  @override
  String get filtersPeriodLabel => 'Period';

  @override
  String get filtersCustomDates => 'Custom dates';

  @override
  String get filterQuickAll => 'All';

  @override
  String get filterQuickWeek => 'Week';

  @override
  String get filterQuickMonth => 'Month';

  @override
  String get sortNewestShort => 'Newest';

  @override
  String get sortOldestShort => 'Oldest';

  @override
  String get sortHighestShort => 'Highest';

  @override
  String get sortLowestShort => 'Lowest';

  @override
  String get searchSimplePlaceholder => 'Search transactions...';

  @override
  String get currentUsdBalanceLabel => 'Current USD';

  @override
  String get currentSypBalanceLabel => 'Current SYP';

  @override
  String convertedAtRateHint(String rate) {
    return 'Combined at 1\$ = $rate SYP';
  }

  @override
  String get tapChartHint => 'Tap any bar or slice for details';

  @override
  String dayShortLabel(int day) {
    return 'Day $day';
  }

  @override
  String get topSpendingTitle => 'Top Spending';

  @override
  String get incomeSourcesTitle => 'Income Sources';

  @override
  String get deleteTransactionTitle => 'Delete this entry?';

  @override
  String get deleteTransactionMessage =>
      'This transaction will be permanently removed from your history and balances.';

  @override
  String get deleteConversionTitle => 'Remove this exchange?';

  @override
  String get deleteConversionMessage =>
      'The exchanged amount will be returned to your USD balance in hand.';

  @override
  String get syncStatusSynced => 'Cloud Sync Active';

  @override
  String get syncStatusSyncing => 'Syncing changes...';

  @override
  String syncStatusPending(int count) {
    return '$count pending upload';
  }

  @override
  String get syncStatusOffline => 'Offline · Changes saved locally';

  @override
  String syncStatusOfflinePending(int count) {
    return 'Offline · $count saved locally';
  }

  @override
  String get syncNowBtn => 'Sync Now';

  @override
  String authSignOutPendingNote(int count) {
    return 'You have $count offline changes saved privately for this account on this device. They will upload automatically the next time you sign in online.';
  }

  @override
  String get navExchange => 'USD Exchange';

  @override
  String get navExchangeShort => 'Exchange';

  @override
  String get exchangePageSubtitle =>
      'Convert your USD income into SYP cash easily';

  @override
  String get exchangeFilterAll => 'All';

  @override
  String get exchangeFilterAvailable => 'Available';

  @override
  String get exchangeFilterCompleted => 'Completed';

  @override
  String get exchangeReadyUsdLabel => 'USD Ready to Exchange';

  @override
  String get exchangeTotalSypReceivedLabel => 'Total SYP Received';

  @override
  String get fullyExchangedBadge => 'Fully exchanged to SYP';

  @override
  String get fullyExchangedNotice =>
      'All of this amount has already been exchanged to SYP.';

  @override
  String get addUsdIncomeBtn => 'Add USD Income';

  @override
  String get noAvailableExchanges =>
      'All your USD incomes have been fully exchanged to SYP.';

  @override
  String get noCompletedExchanges => 'No fully exchanged USD incomes yet.';

  @override
  String get originalAmountLabel => 'Original';

  @override
  String get exchangedAmountLabel => 'Exchanged';

  @override
  String get remainingAmountLabel => 'Remaining';

  @override
  String get filterTypeLabel => 'Type';

  @override
  String get scopeMonth => 'Month';

  @override
  String get scopeYear => 'Year';

  @override
  String get scopeAllTime => 'All Time';

  @override
  String get prevYear => 'Previous year';

  @override
  String get nextYear => 'Next year';

  @override
  String get currentYearBtn => 'This Year';

  @override
  String get selectYearTitle => 'Select Year';

  @override
  String get noIncomeRecordedPeriod => 'No income recorded in this period';

  @override
  String get noBreakdownDataPeriod => 'No matching records for this period.';

  @override
  String get sypUnitNew => 'New';

  @override
  String get sypUnitOld => 'Old';

  @override
  String get rateModeManual => 'Manual';

  @override
  String get rateModeLiveApi => 'Live API';

  @override
  String get rateSourceMarket => 'Market';

  @override
  String get rateSourceCentralBank => 'Central Bank';

  @override
  String get rateBuyLabel => 'Buy';

  @override
  String get rateMidLabel => 'Mid';

  @override
  String get rateSellLabel => 'Sell';

  @override
  String get applyLiveRateBtn => 'Use Live Rate';

  @override
  String get refreshRateTooltip => 'Refresh live rate';

  @override
  String liveRateUpdatedLabel(String time) {
    return 'Updated $time';
  }

  @override
  String get liveRateLoadingLabel => 'Fetching latest USD/SYP rate...';

  @override
  String get liveRateOfflineCachedHint =>
      'Offline — showing last saved live rate.';

  @override
  String get liveRateFetchError =>
      'Could not load live rate. Check your connection and try again.';

  @override
  String get liveRateLimitError =>
      'Too many requests. Please wait a moment and try again.';

  @override
  String get retryBtn => 'Retry';

  @override
  String get toastLiveRateActivated => 'Live exchange rate active';

  @override
  String get refreshAppTooltip => 'Refresh';

  @override
  String get appRefreshedToast => 'Data refreshed';

  @override
  String get appRefreshedOfflineToast => 'Offline — local data refreshed';

  @override
  String get authErrUseGoogleInstead =>
      'This email is registered with Google. Please tap Continue with Google to sign in.';

  @override
  String get authErrUseEmailInstead =>
      'This account uses Email & Password. Please sign in with your email and password.';

  @override
  String get authErrAccountDeleted =>
      'This account has been permanently deleted and can no longer be used to sign in.';

  @override
  String get authErrRecentLoginRequired =>
      'Please confirm your credentials before permanently deleting your account.';

  @override
  String get authDeleteAccountBtn => 'Delete Account';

  @override
  String get authDeleteAccountConfirmTitle => 'Delete Account Permanently?';

  @override
  String get authDeleteAccountConfirmMessage =>
      'This will permanently erase all your transactions, exchanges, and account data. You will not be able to sign in again with this email or Google account.';

  @override
  String get authDeleteTypePrompt => 'Type DELETE in uppercase to confirm';

  @override
  String get authDeleteUppercaseHint =>
      'Please type DELETE in exact uppercase letters';

  @override
  String get authDeleteConfirmBtn => 'Delete Permanently';

  @override
  String get authAccountDeletedToast =>
      'Account and all data permanently deleted';

  @override
  String get authReauthTitle => 'Confirm Password';

  @override
  String get authReauthMessage =>
      'For your security, enter your current password to permanently delete your account.';

  @override
  String get expenseNoIncomeHint =>
      'No income recorded yet — add income before adding an expense';

  @override
  String get expenseSwitchToIncomeBtn => 'Add Income';

  @override
  String expenseAvailableLabel(String amount) {
    return 'Available balance: $amount';
  }

  @override
  String get expenseFullySpentHint =>
      'Available balance is 0 — add income to record more expenses';

  @override
  String get validationNoIncomeForExpense =>
      'You cannot add an expense without recorded income.';

  @override
  String validationExpenseExceedsBalance(String maxUsd, String maxSyp) {
    return 'Expense exceeds your available balance. Max allowed: $maxUsd ($maxSyp).';
  }

  @override
  String get validationIncomeReduceBlocked =>
      'Cannot reduce this income below your existing expenses.';

  @override
  String get validationIncomeDeleteBlocked =>
      'Cannot delete this income because existing expenses depend on it.';

  @override
  String get validationExpenseTitleRequired =>
      'Please enter a title for this expense.';

  @override
  String get validationAmountPositive =>
      'Please enter an amount greater than 0.';

  @override
  String get validationNotesTooLong => 'Notes cannot exceed 500 characters.';

  @override
  String get appVersionLabel => 'Version';
}
