import 'dart:async';

import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/ambient_background.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/keyboard_dismiss_scope.dart';
import 'package:expense_tracker/core/widgets/navigation/app_adaptive_bottom_nav_bar.dart';
import 'package:expense_tracker/core/widgets/navigation/tab_scroll_coordinator.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/navigation/presentation/controllers/app_refresh_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/settings/presentation/widgets/exchange_rate_sheet.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Adaptive Liquid Glass shell driven by [GoRouter] [StatefulNavigationShell].
///
/// Mobile uses a single uncluttered header (Greeting/Title + Rate Chip) and a
/// 5-tab floating glass bottom bar (Overview, Add, Exchange, History, Profile).
class AppShellView extends StatefulWidget {
  const AppShellView({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShellView> createState() => _AppShellViewState();
}

class _AppShellViewState extends State<AppShellView> {
  final TabScrollCoordinator _scrollCoordinator = TabScrollCoordinator();

  void _goBranch(int index) {
    dismissKeyboard();
    final isRetap = index == widget.navigationShell.currentIndex;
    widget.navigationShell.goBranch(
      index,
      initialLocation: isRetap,
    );
    if (isRetap) {
      unawaited(_scrollCoordinator.scrollToTop(index));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDesktop =
        MediaQuery.sizeOf(context).width > AppConstants.desktopSidebarBreakpoint;
    final isNativeIos = PlatformLiquidGlass.isIosNative(context);
    // Read keyboard inset ABOVE Scaffold because `Scaffold(resizeToAvoidBottomInset: true)`
    // zeroes out `viewInsets.bottom` for descendants inside `body`.
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final isKeyboardOpen = keyboardInset > 20;
    final navItems = <AppBottomNavItem>[
      AppBottomNavItem(
        label: l10n.navOverviewShort,
        icon: LucideIcons.house,
        sfSymbol: 'house',
      ),
      AppBottomNavItem(
        label: l10n.navAddShort,
        icon: LucideIcons.circlePlus,
        sfSymbol: 'plus.circle',
      ),
      AppBottomNavItem(
        label: l10n.navExchangeShort,
        icon: LucideIcons.arrowLeftRight,
        sfSymbol: 'arrow.left.arrow.right',
      ),
      AppBottomNavItem(
        label: l10n.navHistoryShort,
        icon: LucideIcons.receiptText,
        sfSymbol: 'clock',
      ),
      AppBottomNavItem(
        label: l10n.navProfileShort,
        icon: LucideIcons.userRound,
        sfSymbol: 'person',
      ),
    ];

    // Detect when ANY root-navigator modal bottom sheet or dialog covers the
    // shell so every nested `StatefulShellBranch` tab immediately unmounts its
    // background `UiKitView`s (preventing iOS Impeller floating white squares
    // over Today's Rate, Select Month, and Exchange bottom sheets).
    final shellRoute = ModalRoute.of(context);
    final isShellCovered =
        shellRoute != null && !shellRoute.isCurrent && shellRoute.isActive;

    return AnimatedBuilder(
      animation: Listenable.merge([
        NativeBackdropFreeze.snapshot,
        NativeBackdropFreeze.unmountNativeViews,
      ]),
      builder: (context, _) {
        final frozenImage = NativeBackdropFreeze.snapshot.value;
        final hasFrozenBackdrop = frozenImage != null;
        final hideBackgroundNative =
            isShellCovered || NativeBackdropFreeze.unmountNativeViews.value;

        final Widget liveShell = TabScrollScope(
          coordinator: _scrollCoordinator,
          child: ActiveBranchScope(
            activeIndex: widget.navigationShell.currentIndex,
            isCoveredByModal: hideBackgroundNative,
            child: AmbientBackground(
              child: isDesktop
                  ? Scaffold(
                      backgroundColor: Colors.transparent,
                      body: Row(
                        children: [
                          _DesktopSidebar(
                            currentIndex: widget.navigationShell.currentIndex,
                            onSelect: _goBranch,
                            l10n: l10n,
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                AppShellHeader(
                                  currentIndex:
                                      widget.navigationShell.currentIndex,
                                  showBrand: false,
                                  hideNativeChrome: hideBackgroundNative,
                                ),
                                Expanded(child: widget.navigationShell),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : Scaffold(
                      backgroundColor: Colors.transparent,
                      // Prevent Scaffold from shrinking the whole screen & squishing
                      // the native iOS Liquid Glass CNTabBar when a keyboard opens.
                      resizeToAvoidBottomInset: false,
                      body: SafeArea(
                        bottom: false,
                        child: Stack(
                          children: [
                            Column(
                              children: [
                                AppShellHeader(
                                  currentIndex:
                                      widget.navigationShell.currentIndex,
                                  showBrand: true,
                                  hideNativeChrome: hideBackgroundNative,
                                ),
                                Expanded(
                                  child: Padding(
                                    padding:
                                        EdgeInsets.only(bottom: keyboardInset),
                                    child: widget.navigationShell,
                                  ),
                                ),
                              ],
                            ),
                            // On native iOS 26/27, unmount CNTabBar whenever ANY
                            // modal/sheet covers the shell (zero background
                            // UiKitViews prevents the Impeller y≈88% overlay
                            // z-order occlusion bug; while frozen, RawImage paints
                            // the pixel-exact native bar). On Android/legacy iOS,
                            // keep the pure-Flutter bar visible unless keyboard opens.
                            if (!isKeyboardOpen)
                              if (isNativeIos)
                                if (!hideBackgroundNative)
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    child: AppAdaptiveBottomNavBar(
                                      items: navItems,
                                      currentIndex:
                                          widget.navigationShell.currentIndex,
                                      onSelect: _goBranch,
                                    ),
                                  )
                                else
                                  const SizedBox.shrink()
                              else
                                Positioned(
                                  left: 14,
                                  right: 14,
                                  bottom: 12,
                                  child: SafeArea(
                                    top: false,
                                    child: AppAdaptiveBottomNavBar(
                                      items: navItems,
                                      currentIndex:
                                          widget.navigationShell.currentIndex,
                                      onSelect: _goBranch,
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        );

        // Always keep identical Stack topology so opening/closing modals never
        // re-parents `liveShell` or resets scroll offsets & form controllers.
        // While frozen, RawImage paints the pixel-exact native UIWindow snapshot
        // edge-to-edge (outside SafeArea/Scaffold for 1:1 UIWindow alignment).
        return Stack(
          fit: StackFit.expand,
          children: [
            liveShell,
            if (hasFrozenBackdrop)
              Positioned.fill(
                child: IgnorePointer(
                  child: RawImage(
                    image: frozenImage,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Clean single-row global header across all app tabs: Brand + Greeting/Title
/// on Start, Exchange Today's Rate Pill + Global Refresh button on End.
class AppShellHeader extends StatelessWidget {
  const AppShellHeader({
    required this.currentIndex,
    required this.showBrand,
    required this.hideNativeChrome,
    super.key,
  });

  final int currentIndex;
  final bool showBrand;
  final bool hideNativeChrome;

  Future<void> _handleRefresh(
    BuildContext context,
    AppRefreshController? refreshCtrl,
  ) async {
    if (refreshCtrl == null || refreshCtrl.isRefreshing.value) return;
    HapticFeedback.lightImpact();
    final l10n = AppLocalizations.of(context);
    final result = await refreshCtrl.refreshAll();
    if (!context.mounted) return;
    switch (result) {
      case AppRefreshResult.refreshed:
        showAppToast(context, l10n.appRefreshedToast);
      case AppRefreshResult.offlineRefreshed:
        showAppToast(context, l10n.appRefreshedOfflineToast);
      case AppRefreshResult.alreadyRefreshing:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final auth = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : null;
    final settings = Get.find<AppSettingsController>();
    final refreshCtrl = Get.isRegistered<AppRefreshController>()
        ? Get.find<AppRefreshController>()
        : null;

    return Obx(() {
      final firstName = auth?.firstName ?? '';
      final settingsVal = settings.settings.value;
      final dailyRate = settingsVal.dailyRate;
      final sypUnit = settingsVal.sypDenomination;
      final isRefreshing = refreshCtrl?.isRefreshing.value ?? false;

      final headline = switch (currentIndex) {
        0 => firstName.isNotEmpty
            ? l10n.greetingHi(firstName)
            : l10n.appTitle,
        1 => l10n.addTransaction,
        2 => l10n.navExchange,
        3 => l10n.historyHeading,
        _ => l10n.navProfile,
      };

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Row(
          children: [
            if (showBrand) ...[
              const _BrandBadge(),
              const SizedBox(width: 11),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    headline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: tokens.textPrimary,
                    ),
                  ),
                  if (currentIndex == 0 && showBrand)
                    Text(
                      l10n.appTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: tokens.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            // Clean Tappable Exchange Rate Pill + Global Refresh Icon Button.
            // Omitted on the Profile tab (`currentIndex == 4`) so Profile keeps a
            // distraction-free header (while Profile body already surfaces Quick
            // Exchange Rate). On all other tabs, keep both controls intact.
            if (currentIndex == 4)
              const SizedBox(height: 38)
            else ...[
              const SizedBox(width: 8),
              NativeGlassScope(
                allowNativeViews: !hideNativeChrome,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      label: l10n.todayRateLabel,
                      button: true,
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: AppGlassButton(
                          label:
                              '1\$ = ${AppFormatters.formatRate(dailyRate, sypDenomination: sypUnit)}',
                          icon: LucideIcons.arrowLeftRight,
                          sfSymbol: 'arrow.left.arrow.right',
                          onPressed: () => ExchangeRateSheet.show(context),
                          variant: AppGlassButtonVariant.glass,
                          height: 38,
                          expand: false,
                          fontSize: 13,
                          borderRadius: GlassThemeTokens.pillRadius,
                          horizontalPadding: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AppGlassIconButton(
                      key: const ValueKey('app_header_refresh_btn'),
                      icon: LucideIcons.refreshCw,
                      sfSymbol: 'arrow.clockwise',
                      tooltip: l10n.refreshAppTooltip,
                      size: 38,
                      iconSize: 16.5,
                      isLoading: isRefreshing,
                      onPressed: () => _handleRefresh(context, refreshCtrl),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.currentIndex,
    required this.onSelect,
    required this.l10n,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final auth = Get.find<AuthController>();

    return SizedBox(
      width: 260,
      child: GlassCard(
        borderRadius: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const _BrandBadge(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.appTitle,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                      ),
                      Text(
                        l10n.navOverviewShort,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: tokens.textMuted,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            _SidebarNavItem(
              icon: LucideIcons.house,
              label: l10n.navOverview,
              selected: currentIndex == 0,
              onTap: () => onSelect(0),
            ),
            const SizedBox(height: 8),
            _SidebarNavItem(
              icon: LucideIcons.circlePlus,
              label: l10n.navAdd,
              selected: currentIndex == 1,
              onTap: () => onSelect(1),
            ),
            const SizedBox(height: 8),
            _SidebarNavItem(
              icon: LucideIcons.arrowLeftRight,
              label: l10n.navExchange,
              selected: currentIndex == 2,
              onTap: () => onSelect(2),
            ),
            const SizedBox(height: 8),
            _SidebarNavItem(
              icon: LucideIcons.receiptText,
              label: l10n.navTransactions,
              selected: currentIndex == 3,
              onTap: () => onSelect(3),
            ),
            const SizedBox(height: 8),
            _SidebarNavItem(
              icon: LucideIcons.userRound,
              label: l10n.navProfile,
              selected: currentIndex == 4,
              onTap: () => onSelect(4),
            ),
            const Spacer(),
            Obx(() {
              return InkWell(
                onTap: () => onSelect(4),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: currentIndex == 4
                        ? tokens.primarySoft
                        : tokens.glassSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: currentIndex == 4
                          ? tokens.primary.withValues(alpha: 0.35)
                          : tokens.glassBorderSubtle,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: tokens.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          auth.initials,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              auth.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                              ),
                            ),
                            Text(
                              auth.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    return Material(
      color: selected ? tokens.primarySoft : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? tokens.primary.withValues(alpha: 0.35)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? tokens.primary : tokens.textMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? tokens.primary : tokens.textMuted,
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

class _BrandBadge extends StatelessWidget {
  const _BrandBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x402563EB),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image(
          image: AppAssets.providerFor(AppAssets.appIcon),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}
