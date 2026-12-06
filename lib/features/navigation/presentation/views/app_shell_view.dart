import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/ambient_background.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/keyboard_dismiss_scope.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/settings/presentation/widgets/exchange_rate_sheet.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Adaptive Liquid Glass shell driven by [GoRouter] [StatefulNavigationShell].
///
/// Mobile uses a single uncluttered header (Greeting/Title + Rate Chip) and a
/// 4-tab floating glass bottom bar (Overview, Add, History, Profile).
class AppShellView extends StatelessWidget {
  const AppShellView({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _goBranch(int index) {
    dismissKeyboard();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDesktop =
        MediaQuery.sizeOf(context).width > AppConstants.desktopSidebarBreakpoint;

    return AmbientBackground(
      child: isDesktop
          ? Scaffold(
              backgroundColor: Colors.transparent,
              body: Row(
                children: [
                  _DesktopSidebar(
                    currentIndex: navigationShell.currentIndex,
                    onSelect: _goBranch,
                    l10n: l10n,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _CleanAppHeader(
                          currentIndex: navigationShell.currentIndex,
                          showBrand: false,
                        ),
                        const _SyncStatusBanner(),
                        Expanded(child: navigationShell),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Column(
                      children: [
                        _CleanAppHeader(
                          currentIndex: navigationShell.currentIndex,
                          showBrand: true,
                        ),
                        const _SyncStatusBanner(),
                        Expanded(child: navigationShell),
                      ],
                    ),
                    if (MediaQuery.viewInsetsOf(context).bottom <= 100)
                      Positioned(
                        left: 14,
                        right: 14,
                        bottom: 12,
                        child: SafeArea(
                          top: false,
                          child: _FloatingGlassBottomBar(
                            currentIndex: navigationShell.currentIndex,
                            onSelect: _goBranch,
                            l10n: l10n,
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

/// Clean single-row header: Brand + Greeting/Section Title on Start,
/// Exchange Rate Chip on End (Profile now lives cleanly in the bottom nav bar).
class _CleanAppHeader extends StatelessWidget {
  const _CleanAppHeader({
    required this.currentIndex,
    required this.showBrand,
  });

  final int currentIndex;
  final bool showBrand;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final auth = Get.find<AuthController>();
    final settings = Get.find<AppSettingsController>();

    return Obx(() {
      final firstName = auth.firstName;
      final dailyRate = settings.settings.value.dailyRate;

      final headline = switch (currentIndex) {
        0 => firstName.isNotEmpty
            ? l10n.greetingHi(firstName)
            : l10n.appTitle,
        1 => l10n.addTransaction,
        2 => l10n.historyHeading,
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
            const SizedBox(width: 10),

            // Clean Tappable Exchange Rate Pill
            Tooltip(
              message: l10n.todayRateLabel,
              child: InkWell(
                onTap: () => ExchangeRateSheet.show(context),
                borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: tokens.glassGradientStart,
                    borderRadius:
                        BorderRadius.circular(GlassThemeTokens.pillRadius),
                    border: Border.all(color: tokens.glassBorder),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.shadowColor,
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.arrowLeftRight,
                        size: 13.5,
                        color: tokens.primary,
                      ),
                      const SizedBox(width: 6),
                      LtrNumberText(
                        '1\$ = ${AppFormatters.formatRate(dailyRate)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
              icon: LucideIcons.receiptText,
              label: l10n.navTransactions,
              selected: currentIndex == 2,
              onTap: () => onSelect(2),
            ),
            const SizedBox(height: 8),
            _SidebarNavItem(
              icon: LucideIcons.userRound,
              label: l10n.navProfile,
              selected: currentIndex == 3,
              onTap: () => onSelect(3),
            ),
            const Spacer(),
            Obx(() {
              return InkWell(
                onTap: () => onSelect(3),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: currentIndex == 3
                        ? tokens.primarySoft
                        : tokens.glassSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: currentIndex == 3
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

class _FloatingGlassBottomBar extends StatelessWidget {
  const _FloatingGlassBottomBar({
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

    Widget buildItem(int idx, IconData icon, String label) {
      final selected = currentIndex == idx;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => onSelect(idx),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            decoration: BoxDecoration(
              color: selected ? tokens.primarySoft : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? tokens.primary : tokens.textMuted,
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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

    return GlassCard(
      borderRadius: 24,
      enableBlur: true,
      blurSigma: 10,
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          buildItem(0, LucideIcons.house, l10n.navOverviewShort),
          buildItem(1, LucideIcons.circlePlus, l10n.navAddShort),
          buildItem(2, LucideIcons.receiptText, l10n.navHistoryShort),
          buildItem(3, LucideIcons.userRound, l10n.navProfileShort),
        ],
      ),
    );
  }
}

class _SyncStatusBanner extends StatelessWidget {
  const _SyncStatusBanner();

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<OfflineSyncEngine>()) {
      return const SizedBox.shrink();
    }

    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final auth = Get.find<AuthController>();
    final settings = Get.find<AppSettingsController>();
    final syncEngine = Get.find<OfflineSyncEngine>();

    return Obx(() {
      final isCloud = auth.user.value?.isCloudAccount ?? false;
      if (!isCloud || !syncEngine.isCloudSyncEnabled) {
        return const SizedBox.shrink();
      }

      final isOnline = settings.isOnline.value;
      final status = syncEngine.status.value;
      final pending = syncEngine.pendingCount.value;

      final showBanner = !isOnline ||
          status == SyncStatus.offline ||
          status == SyncStatus.syncing ||
          status == SyncStatus.error ||
          pending > 0;

      if (!showBanner) return const SizedBox.shrink();

      final bool isOfflineState = !isOnline || status == SyncStatus.offline;
      final bool isSyncingState = status == SyncStatus.syncing;
      final Color accent = isOfflineState ? tokens.danger : tokens.primary;
      final String label;
      if (isOfflineState) {
        label = pending > 0
            ? l10n.syncStatusOfflinePending(pending)
            : l10n.syncStatusOffline;
      } else if (isSyncingState) {
        label = l10n.syncStatusSyncing;
      } else {
        label = l10n.syncStatusPending(pending);
      }

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              if (isSyncingState)
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: accent,
                  ),
                )
              else
                Icon(
                  isOfflineState ? LucideIcons.wifiOff : LucideIcons.cloudUpload,
                  size: 14,
                  color: accent,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
              if (!isOfflineState && !isSyncingState)
                GestureDetector(
                  onTap: () => syncEngine.syncNow(),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Text(
                      l10n.syncNowBtn,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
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
        child: Image.asset(
          AppAssets.appIcon,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
