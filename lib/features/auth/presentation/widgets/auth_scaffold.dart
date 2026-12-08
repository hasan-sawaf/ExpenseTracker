import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/platform/ui/ios/auth_sequential_page.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/ambient_background.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/app_illustration.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shared responsive Liquid Glass layout for Login, Register, and Forgot Password screens.
///
/// - **Strict iOS vs Android separation**: On iOS 26/27, the entire Auth screen
///   runs inside `NativeGlassScope(allowNativeViews: true, ignoreRouteCover: true)`
///   so every button (`Back`, `Theme`, `Language`, `Sign In`, `Continue with
///   Google`, `Create Account`, `Send Reset Link`) renders continuously as
///   genuine native Apple iOS 26/27 Liquid Glass (`UIButton.Configuration.glass()`
///   / `.prominentGlass()`) across push and top-bar back navigation with zero
///   fallback swap flashes.
/// - On Android / Desktop / Web, every button routes strictly to `ui/android/`
///   Material 3 controls with zero iOS UIKit code.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.formChild,
    this.footer,
    this.errorBannerText,
    this.successBannerText,
    this.headerIllustrationAsset,
    this.onBack,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget formChild;
  final Widget? footer;
  final String? errorBannerText;
  final String? successBannerText;
  final String? headerIllustrationAsset;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    // During sequential iOS Auth route handoffs, completely unmount this
    // scaffold (including all native UiKitViews) while invisible so two Auth
    // routes NEVER overlap UiKitViews — while keeping page State alive.
    if (!AuthRouteVisibilityScope.isRenderedOf(context)) {
      return const SizedBox.shrink();
    }

    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final settingsController = Get.find<AppSettingsController>();
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final hasSharedBg = AuthSharedBackgroundScope.hasSharedBackground(context);

    final Widget bodyContent = SafeArea(
      child: Column(
        children: [
                // Per-page top utility bar (slides naturally with each Auth page)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      if (onBack != null)
                        AppGlassIconButton(
                          onPressed: onBack!,
                          icon: isRtl
                              ? LucideIcons.arrowRight
                              : LucideIcons.arrowLeft,
                          sfSymbol: isRtl ? 'arrow.right' : 'arrow.left',
                          tooltip: l10n.authBackToSignIn,
                          size: 40,
                          iconSize: 18,
                        )
                      else
                        const SizedBox(width: 40, height: 40),
                      const Spacer(),
                      Obx(() {
                        final settings = settingsController.settings.value;
                        final isArabic = settings.isArabic;
                        final isDark = settings.themeMode == ThemeMode.dark ||
                            (settings.themeMode == ThemeMode.system &&
                                platformBrightness == Brightness.dark);
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppGlassIconButton(
                              onPressed: () => settingsController.toggleTheme(
                                MediaQuery.platformBrightnessOf(context),
                              ),
                              icon:
                                  isDark ? LucideIcons.sun : LucideIcons.moon,
                              sfSymbol: isDark ? 'sun.max' : 'moon',
                              tooltip: l10n.toggleThemeAria,
                              tint: isDark
                                  ? const Color(0xFFFBBF24)
                                  : tokens.primary,
                              size: 40,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 8),
                            AppGlassButton(
                              label: isArabic ? 'English' : 'العربية',
                              icon: LucideIcons.globe,
                              sfSymbol: 'globe',
                              onPressed: settingsController.toggleLanguage,
                              variant: AppGlassButtonVariant.glass,
                              height: 40,
                              expand: false,
                              fontSize: 13,
                              borderRadius: GlassThemeTokens.pillRadius,
                              horizontalPadding: 14,
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Optional custom illustration or luminous brand icon
                            if (headerIllustrationAsset != null)
                              AppIllustration(
                                assetPath: headerIllustrationAsset!,
                                size: 112,
                                haloColor: tokens.primary,
                              )
                            else
                              Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: tokens.primary
                                          .withValues(alpha: 0.28),
                                      blurRadius: 24,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image(
                                    image:
                                        AppAssets.providerFor(AppAssets.appIcon),
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                    filterQuality: FilterQuality.medium,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 18),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14.5,
                                height: 1.4,
                                color: tokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 22),
                            GlassCard(
                              padding: const EdgeInsets.all(22),
                              borderRadius: 24,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _AnimatedStatusBanner(
                                    text: errorBannerText,
                                    isError: true,
                                  ),
                                  _AnimatedStatusBanner(
                                    text: successBannerText,
                                    isError: false,
                                  ),
                                  formChild,
                                ],
                              ),
                            ),
                            if (footer != null) ...[
                              const SizedBox(height: 20),
                              footer!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
      ),
    );

    Widget page = Scaffold(
      backgroundColor: hasSharedBg ? Colors.transparent : tokens.canvasBg,
      body: hasSharedBg ? bodyContent : AmbientBackground(child: bodyContent),
    );

    if (onBack != null) {
      // Allow returning to Sign In ONLY via the top-bar back arrow button
      // (disables swipe-back gestures and system back navigation).
      page = PopScope(canPop: false, child: page);
    }

    return NativeGlassScope(
      allowNativeViews: true,
      ignoreRouteCover: true,
      child: page,
    );
  }
}

class _AnimatedStatusBanner extends StatelessWidget {
  const _AnimatedStatusBanner({
    required this.text,
    required this.isError,
  });

  final String? text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final hasText = text != null && text!.trim().isNotEmpty;
    final fg = isError ? tokens.danger : tokens.success;
    final bg = isError ? tokens.dangerBg : tokens.successBg;

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: hasText
          ? Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: fg.withValues(alpha: 0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isError ? LucideIcons.circleAlert : LucideIcons.circleCheck,
                    size: 18,
                    color: fg,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
