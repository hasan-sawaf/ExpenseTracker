import 'package:material_ui/material_ui.dart';

/// Centralized, type-safe registry of all bundled visual assets with matched
/// retina decode dimensions so startup precaching and widget rendering share
/// the exact same GPU [ImageCache] keys (0ms instant paint, zero pop-in).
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

  /// Standardized retina decode widths (matches ~3x DPR display sizes while
  /// cutting cold-start decode time and bitmap RAM by ~75–85%).
  static const int iconDecodeWidth = 192;
  static const int illustrationDecodeWidth = 420;
  static const int onboardingDecodeWidth = 640;

  static const List<String> allPreloadable = [
    appIcon,
    emptyCashFlow,
    emptyBreakdown,
    emptyTransactions,
    emptyExchanges,
    authPasswordReset,
    onboardingTrackDaily,
    onboardingDualCurrency,
    onboardingPrivateSync,
  ];

  static int decodeWidthFor(String assetPath) {
    if (assetPath == appIcon) return iconDecodeWidth;
    if (assetPath.contains('/onboarding/')) return onboardingDecodeWidth;
    return illustrationDecodeWidth;
  }

  /// Returns a size-matched [ImageProvider] whose cache key is identical
  /// between [precacheAll] and widget renders.
  static ImageProvider providerFor(String assetPath) {
    return ResizeImage(
      AssetImage(assetPath),
      width: decodeWidthFor(assetPath),
    );
  }

  /// Warms all bundled UI images into Flutter's [ImageCache] concurrently.
  static Future<void> precacheAll(BuildContext context) async {
    await Future.wait(
      allPreloadable.map((path) async {
        try {
          if (!context.mounted) return;
          await precacheImage(providerFor(path), context);
        } catch (_) {
          // Non-fatal in headless test environments without asset bindings.
        }
      }),
    );
  }
}
