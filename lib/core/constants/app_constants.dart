/// Application-wide constants mirrored from the Money Tracker domain & UI specs.
abstract final class AppConstants {
  /// Default SYP per 1 USD exchange rate.
  static const double defaultExchangeRate = 15000;

  /// Step increment/decrement for the topbar exchange rate stepper.
  static const double exchangeRateStep = 500;

  /// Minimum allowed exchange rate via stepper decrement.
  static const double minStepperRate = 500;

  /// Floating-point tolerance when validating total converted USD <= income amount.
  static const double conversionTolerance = 0.001;

  /// Maximum character lengths matching backend validation rules.
  static const int maxTransactionNotesLength = 500;
  static const int maxConversionNotesLength = 200;

  /// Responsive layout breakpoints matching the Liquid Glass web UI.
  static const double desktopSidebarBreakpoint = 960;
  static const double tabletGridBreakpoint = 1120;
  static const double mobileSingleColBreakpoint = 640;

  /// Search input debounce duration for TransactionsBloc.
  static const Duration searchDebounce = Duration(milliseconds: 250);

  /// SharedPreferences storage keys.
  static const String prefLangKey = 'expenseTracker_lang';
  static const String prefThemeKey = 'expenseTracker_theme';
  static const String prefDailyRateKey = 'expenseTracker_dailyRate';
  static const String prefDisplayCurrencyKey = 'expenseTracker_displayCurrency';
  static const String prefActivePageKey = 'expenseTracker_activePage';
  static const String prefHasSeenOnboardingKey =
      'expenseTracker_hasSeenOnboarding';
  static const String prefLocalTransactionsPrefix =
      'expenseTracker_localTx_';
  static const String prefLocalAuthAccountsKey =
      'expenseTracker_localAccounts';
  static const String prefLocalCurrentUserKey =
      'expenseTracker_localCurrentUser';
}
