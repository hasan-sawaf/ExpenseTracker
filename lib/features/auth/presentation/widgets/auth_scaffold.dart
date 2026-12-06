import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/ambient_background.dart';
import 'package:expense_tracker/core/widgets/app_illustration.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shared responsive Liquid Glass layout for Login, Register, and Forgot Password screens.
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
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final settingsController = Get.find<AppSettingsController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Clean minimal top utility bar (optional Back + Theme + Language)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    if (onBack != null)
                      _GlassIconPill(
                        onTap: onBack!,
                        icon: Directionality.of(context) == TextDirection.rtl
                            ? LucideIcons.arrowRight
                            : LucideIcons.arrowLeft,
                        tooltip: l10n.authBackToSignIn,
                      )
                    else
                      const SizedBox(width: 40),
                    const Spacer(),
                    Obx(() {
                      final isArabic = settingsController.isArabic;
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _GlassIconPill(
                            onTap: () => settingsController.toggleTheme(
                              MediaQuery.platformBrightnessOf(context),
                            ),
                            icon: isDark ? LucideIcons.sun : LucideIcons.moon,
                            tooltip: l10n.toggleThemeAria,
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: settingsController.toggleLanguage,
                            borderRadius: BorderRadius.circular(
                              GlassThemeTokens.pillRadius,
                            ),
                            child: Container(
                              height: 38,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tokens.glassSoft,
                                borderRadius: BorderRadius.circular(
                                  GlassThemeTokens.pillRadius,
                                ),
                                border: Border.all(color: tokens.glassBorder),
                              ),
                              child: Text(
                                isArabic ? 'EN' : 'ع',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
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
                                    color:
                                        tokens.primary.withValues(alpha: 0.28),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Image(
                                  image: AppAssets.providerFor(AppAssets.appIcon),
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
        ),
      ),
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

class _GlassIconPill extends StatelessWidget {
  const _GlassIconPill({
    required this.onTap,
    required this.icon,
    required this.tooltip,
  });

  final VoidCallback onTap;
  final IconData icon;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tokens.glassSoft,
            borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
            border: Border.all(color: tokens.glassBorder),
          ),
          child: Icon(icon, size: 18, color: tokens.textPrimary),
        ),
      ),
    );
  }
}
