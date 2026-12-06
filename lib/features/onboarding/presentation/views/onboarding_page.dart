import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/ambient_background.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await Get.find<AuthController>().completeOnboarding();
  }

  void _next() {
    if (_currentIndex < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final settingsController = Get.find<AppSettingsController>();
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final slides = [
      _OnboardingSlideData(
        imageAsset: AppAssets.onboardingTrackDaily,
        title: l10n.onboardingSlide1Title,
        description: l10n.onboardingSlide1Desc,
        haloColor: tokens.primary,
      ),
      _OnboardingSlideData(
        imageAsset: AppAssets.onboardingDualCurrency,
        title: l10n.onboardingSlide2Title,
        description: l10n.onboardingSlide2Desc,
        haloColor: tokens.income,
      ),
      _OnboardingSlideData(
        imageAsset: AppAssets.onboardingPrivateSync,
        title: l10n.onboardingSlide3Title,
        description: l10n.onboardingSlide3Desc,
        haloColor: tokens.primary,
      ),
    ];

    final isLast = _currentIndex == slides.length - 1;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  // Top Bar: Language Toggle + Skip Pill
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Obx(() {
                          final isArabic = settingsController.isArabic;
                          return InkWell(
                            onTap: settingsController.toggleLanguage,
                            borderRadius: BorderRadius.circular(
                              GlassThemeTokens.pillRadius,
                            ),
                            child: Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tokens.glassSoft,
                                borderRadius: BorderRadius.circular(
                                  GlassThemeTokens.pillRadius,
                                ),
                                border: Border.all(color: tokens.glassBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.globe,
                                    size: 14,
                                    color: tokens.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isArabic ? 'English' : 'العربية',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: isLast ? 0 : 1,
                          child: IgnorePointer(
                            ignoring: isLast,
                            child: TextButton(
                              onPressed: _finish,
                              style: TextButton.styleFrom(
                                foregroundColor: tokens.textMuted,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                              ),
                              child: Text(
                                l10n.onboardingSkip,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Slides PageView
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: slides.length,
                      onPageChanged: (index) =>
                          setState(() => _currentIndex = index),
                      itemBuilder: (context, index) {
                        final slide = slides[index];
                        final active = index == _currentIndex;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                flex: 5,
                                child: AnimatedScale(
                                  duration: const Duration(milliseconds: 360),
                                  curve: Curves.easeOutBack,
                                  scale: active ? 1.0 : 0.92,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      maxWidth: 290,
                                      maxHeight: 290,
                                    ),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          slide.haloColor.withValues(alpha: 0.14),
                                          slide.haloColor.withValues(alpha: 0.0),
                                        ],
                                      ),
                                    ),
                                    child: Image(
                                      image: AppAssets.providerFor(
                                        slide.imageAsset,
                                      ),
                                      fit: BoxFit.contain,
                                      gaplessPlayback: true,
                                      filterQuality: FilterQuality.medium,
                                      frameBuilder: (
                                        context,
                                        child,
                                        frame,
                                        wasSynchronouslyLoaded,
                                      ) {
                                        if (wasSynchronouslyLoaded) {
                                          return child;
                                        }
                                        return AnimatedOpacity(
                                          opacity: frame == null ? 0.0 : 1.0,
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          curve: Curves.easeOut,
                                          child: child,
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              Text(
                                slide.title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  height: 1.2,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 340),
                                child: Text(
                                  slide.description,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 1.55,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ),
                              const Spacer(),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // Bottom Indicator + Primary CTA
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(slides.length, (i) {
                            final selected = i == _currentIndex;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 8,
                              width: selected ? 28 : 8,
                              decoration: BoxDecoration(
                                color: selected
                                    ? tokens.primary
                                    : tokens.hintColor.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(
                                  GlassThemeTokens.pillRadius,
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: FilledButton(
                            onPressed: _next,
                            style: FilledButton.styleFrom(
                              backgroundColor: tokens.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isLast
                                      ? l10n.onboardingGetStarted
                                      : l10n.onboardingNext,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  isRtl
                                      ? LucideIcons.arrowLeft
                                      : LucideIcons.arrowRight,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.imageAsset,
    required this.title,
    required this.description,
    required this.haloColor,
  });

  final String imageAsset;
  final String title;
  final String description;
  final Color haloColor;
}
