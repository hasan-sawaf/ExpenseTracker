import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/ambient_background.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/auth/presentation/widgets/auth_account_sheet.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Adaptive Liquid Glass shell driven by [GoRouter] [StatefulNavigationShell]
/// and reactive GetX [AppSettingsController].
class AppShellView extends StatelessWidget {
  const AppShellView({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _goBranch(int index) {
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

    final mainColumn = Column(
      children: [
        const _GlobalTopBar(),
        Expanded(child: navigationShell),
      ],
    );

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
                  Expanded(child: mainColumn),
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
                        _MobileBrandHeader(l10n: l10n),
                        Expanded(child: mainColumn),
                      ],
                    ),
                    if (MediaQuery.viewInsetsOf(context).bottom <= 100)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 10,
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

    return SizedBox(
      width: 258,
      child: GlassCard(
        borderRadius: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.appSubtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: tokens.textMuted,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SidebarNavItem(
              icon: LucideIcons.layoutDashboard,
              label: l10n.navOverview,
              selected: currentIndex == 0,
              onTap: () => onSelect(0),
            ),
            const SizedBox(height: 6),
            _SidebarNavItem(
              icon: LucideIcons.circlePlus,
              label: l10n.navAdd,
              selected: currentIndex == 1,
              onTap: () => onSelect(1),
            ),
            const SizedBox(height: 6),
            _SidebarNavItem(
              icon: LucideIcons.list,
              label: l10n.navTransactions,
              selected: currentIndex == 2,
              onTap: () => onSelect(2),
            ),
            const Spacer(),
            const Divider(height: 24),
            const _ConnectionStatusPill(),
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                    fontWeight: FontWeight.w600,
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

class _MobileBrandHeader extends StatelessWidget {
  const _MobileBrandHeader({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Row(
        children: [
          const _BrandBadge(),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.appTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
            ),
          ),
          const _ConnectionStatusPill(),
        ],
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
          borderRadius: BorderRadius.circular(16),
          onTap: () => onSelect(idx),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: selected ? tokens.primarySoft : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? tokens.primary : tokens.textMuted,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selected ? tokens.primary : tokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return GlassCard(
      borderRadius: 22,
      enableBlur: true,
      blurSigma: 10,
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          buildItem(0, LucideIcons.layoutDashboard, l10n.navOverview),
          buildItem(1, LucideIcons.circlePlus, l10n.navAdd),
          buildItem(2, LucideIcons.list, l10n.navTransactions),
        ],
      ),
    );
  }
}

class _GlobalTopBar extends StatelessWidget {
  const _GlobalTopBar();

  Future<void> _showRateEditDialog(
    BuildContext context,
    AppSettingsController ctrl,
    AppLocalizations l10n,
  ) async {
    final textCtrl = TextEditingController(
      text: ctrl.dailyRate.round().toString(),
    );
    final confirmed = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.todayRateLabel),
        content: TextField(
          controller: textCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: false),
          autofocus: true,
          decoration: InputDecoration(
            prefixText: '${l10n.rateUnitPrefix} ',
            suffixText: ' ${l10n.rateUnitSuffix}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(textCtrl.text.trim());
              if (val != null && val > 0) Navigator.of(ctx).pop(val);
            },
            child: Text(l10n.saveChanges),
          ),
        ],
      ),
    );
    textCtrl.dispose();

    if (confirmed != null) {
      await ctrl.setDailyRate(confirmed);
      if (context.mounted) {
        showAppToast(context, l10n.toastRateUpdated);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final ctrl = Get.find<AppSettingsController>();

    return Obx(() {
      final s = ctrl.settings.value;
      final isDark = Theme.of(context).brightness == Brightness.dark;

      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
        child: GlassCard(
          borderRadius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Today's Exchange Rate Stepper Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.glassSoft,
                  borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
                  border: Border.all(color: tokens.glassBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.arrowLeftRight,
                      size: 15,
                      color: tokens.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.todayRateLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MiniStepperBtn(
                      icon: LucideIcons.minus,
                      tooltip: l10n.decreaseRateAria,
                      onTap: () async {
                        await ctrl.decrementDailyRate();
                        if (context.mounted) {
                          showAppToast(context, l10n.toastRateUpdated);
                        }
                      },
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _showRateEditDialog(context, ctrl, l10n),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        child: LtrNumberText(
                          '1\$ = ${AppFormatters.formatRate(s.dailyRate)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    _MiniStepperBtn(
                      icon: LucideIcons.plus,
                      tooltip: l10n.increaseRateAria,
                      onTap: () async {
                        await ctrl.incrementDailyRate();
                        if (context.mounted) {
                          showAppToast(context, l10n.toastRateUpdated);
                        }
                      },
                    ),
                  ],
                ),
              ),

              // Display Currency Selector + Animated Theme + Animated Language
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PopupMenuButton<DisplayCurrencyMode>(
                    initialValue: s.displayCurrency,
                    onSelected: ctrl.setDisplayCurrency,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: DisplayCurrencyMode.both,
                        child: Text(l10n.viewBoth),
                      ),
                      PopupMenuItem(
                        value: DisplayCurrencyMode.usd,
                        child: Text(l10n.viewUSD),
                      ),
                      PopupMenuItem(
                        value: DisplayCurrencyMode.syp,
                        child: Text(l10n.viewSYP),
                      ),
                    ],
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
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
                          Text(
                            switch (s.displayCurrency) {
                              DisplayCurrencyMode.both => l10n.viewBoth,
                              DisplayCurrencyMode.usd => l10n.viewUSD,
                              DisplayCurrencyMode.syp => l10n.viewSYP,
                            },
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            LucideIcons.chevronDown,
                            size: 14,
                            color: tokens.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedThemeToggle(
                    isDark: isDark,
                    tooltip: l10n.toggleThemeAria,
                    onToggle: () => ctrl.toggleTheme(
                      MediaQuery.platformBrightnessOf(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedLangToggle(
                    isArabic: s.isArabic,
                    tooltip: l10n.toggleLangAria,
                    onToggle: ctrl.toggleLanguage,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _MiniStepperBtn extends StatelessWidget {
  const _MiniStepperBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.glassGradientStart,
            border: Border.all(color: tokens.glassBorder),
          ),
          child: Icon(icon, size: 12, color: tokens.textPrimary),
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
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [
          BoxShadow(
            color: Color(0x472563EB),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Image.asset(
          'assets/icons/app_icon.png',
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _ConnectionStatusPill extends StatelessWidget {
  const _ConnectionStatusPill();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final ctrl = Get.find<AppSettingsController>();

    return Obx(() {
      final isOnline = ctrl.isOnline.value;
      final color = isOnline ? tokens.success : tokens.danger;
      final bg = isOnline ? tokens.successBg : tokens.dangerBg;

      return InkWell(
        borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
        onTap: () => AuthAccountSheet.show(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                isOnline ? l10n.apiOnline : l10n.apiOffline,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
