/// Centralized, type-safe registry of all bundled visual assets.
///
/// Mirrors the clean `assets/` folder hierarchy:
/// - `assets/icons/` — brand & adaptive launcher icons
/// - `assets/illustrations/onboarding/` — first-launch onboarding visuals
/// - `assets/illustrations/empty_states/` — clean empty-state graphics
/// - `assets/illustrations/auth/` — authentication flow visuals
abstract final class AppAssets {
  // Brand Icons
  static const String appIcon = 'assets/icons/app_icon.png';

  // Onboarding Illustrations
  static const String onboardingTrackDaily =
      'assets/illustrations/onboarding/track_daily.png';
  static const String onboardingDualCurrency =
      'assets/illustrations/onboarding/dual_currency.png';
  static const String onboardingPrivateSync =
      'assets/illustrations/onboarding/private_sync.png';

  // Empty-State Illustrations
  static const String emptyTransactions =
      'assets/illustrations/empty_states/empty_transactions.png';
  static const String emptyCashFlow =
      'assets/illustrations/empty_states/empty_cash_flow.png';
  static const String emptyBreakdown =
      'assets/illustrations/empty_states/empty_breakdown.png';
  static const String emptyExchanges =
      'assets/illustrations/empty_states/empty_exchanges.png';

  // Auth Illustrations
  static const String authPasswordReset =
      'assets/illustrations/auth/password_reset.png';
}
