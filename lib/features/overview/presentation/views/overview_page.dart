import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/conversions/presentation/views/convert_income_sheet.dart';
import 'package:expense_tracker/features/overview/presentation/controllers/overview_controller.dart';
import 'package:expense_tracker/features/overview/presentation/widgets/cash_flow_chart_card.dart';
import 'package:expense_tracker/features/overview/presentation/widgets/category_flow_card.dart';
import 'package:expense_tracker/features/overview/presentation/widgets/usd_conversions_panel.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/cash_wallet_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 1: Daily-use Monthly Overview with centered Month Switcher,
/// Unified Hero Balance Card (Net + Income/Spent split + Spent progress bar),
/// Spacious Quick-Action Row, 2-Column Cash Wallets Strip, Charts, and Conversions.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  Future<void> _openMonthPickerSheet(
    BuildContext context, {
    required int year,
    required int month,
    required String languageCode,
    required void Function(int y, int m) onSelected,
  }) async {
    final l10n = AppLocalizations.of(context);
    var pickerYear = year;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final tokens = ctx.glass;
            final isRtl = Directionality.of(ctx) == TextDirection.rtl;

            return SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: GlassCard(
                    enableBlur: true,
                    blurSigma: 14,
                    borderRadius: GlassThemeTokens.modalRadius,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: tokens.hintColor.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.selectMonthTitle,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () =>
                                    setModalState(() => pickerYear--),
                                icon: Icon(
                                  isRtl
                                      ? LucideIcons.chevronRight
                                      : LucideIcons.chevronLeft,
                                  size: 18,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              LtrNumberText(
                                '$pickerYear',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.primary,
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    setModalState(() => pickerYear++),
                                icon: Icon(
                                  isRtl
                                      ? LucideIcons.chevronLeft
                                      : LucideIcons.chevronRight,
                                  size: 18,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 12,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.35,
                        ),
                        itemBuilder: (_, idx) {
                          final m = idx + 1;
                          final isSelected = m == month && pickerYear == year;
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              onSelected(pickerYear, m);
                              Navigator.of(ctx).pop();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? tokens.primary
                                    : tokens.glassSoft,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? tokens.primary
                                      : tokens.glassBorderSubtle,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    AppFormatters.monthShortName(
                                      m,
                                      languageCode: languageCode,
                                    ),
                                    softWrap: false,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? Colors.white
                                          : tokens.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final overviewCtrl = Get.find<OverviewController>();
    final settingsCtrl = Get.find<AppSettingsController>();
    final txCtrl = Get.find<TransactionsController>();
    final formCtrl = Get.find<TransactionFormController>();

    return Obx(() {
      final settings = settingsCtrl.settings.value;
      final lang = settings.locale.languageCode;
      final displayCurrency = settings.displayCurrency;
      final summary = overviewCtrl.summary.value;
      final year = overviewCtrl.year.value;
      final month = overviewCtrl.month.value;
      final flowMode = overviewCtrl.flowMode.value;
      final breakdownType = overviewCtrl.breakdownType.value;

      final now = DateTime.now().toUtc();
      final isCurrentMonth = year == now.year && month == now.month;

      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final chartsSideBySide = width >= AppConstants.tabletGridBreakpoint;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
                children: [
                  // 1. Clean Centered Month Switcher
                  _MonthSwitcherBar(
                    year: year,
                    month: month,
                    languageCode: lang,
                    isCurrentMonth: isCurrentMonth,
                    l10n: l10n,
                    onPrev: overviewCtrl.previousMonth,
                    onNext: overviewCtrl.nextMonth,
                    onJumpCurrent: overviewCtrl.jumpToCurrentMonth,
                    onTapLabel: () => _openMonthPickerSheet(
                      context,
                      year: year,
                      month: month,
                      languageCode: lang,
                      onSelected: overviewCtrl.selectMonth,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Unified Hero Balance Card (Net + Income/Spent + Progress)
                  _HeroBalanceCard(
                    summary: summary,
                    displayCurrency: displayCurrency,
                    languageCode: lang,
                    l10n: l10n,
                  ),
                  const SizedBox(height: 14),

                  // 3. Spacious 2-Button Quick-Action Row
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionButton(
                          label: l10n.quickAddExpense,
                          icon: LucideIcons.arrowDownLeft,
                          color: context.glass.expense,
                          bgColor: context.glass.expenseBg,
                          borderColor: context.glass.expenseBorder,
                          onTap: () {
                            formCtrl.prepareQuickAdd(TransactionType.expense);
                            context.go(AppRoutes.add);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickActionButton(
                          label: l10n.quickAddIncome,
                          icon: LucideIcons.arrowUpRight,
                          color: context.glass.income,
                          bgColor: context.glass.incomeBg,
                          borderColor: context.glass.incomeBorder,
                          onTap: () {
                            formCtrl.prepareQuickAdd(TransactionType.income);
                            context.go(AppRoutes.add);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 4. Clean 2-Column Physical Cash Wallets Strip
                  _CashWalletsStrip(
                    wallet: summary?.wallet ?? CashWalletEntity.empty,
                    languageCode: lang,
                    l10n: l10n,
                  ),
                  const SizedBox(height: 16),

                  // 5. Flow Charts (Side-by-side on wide screens, stacked on mobile)
                  if (chartsSideBySide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 135,
                          child: CashFlowChartCard(
                            summary: summary,
                            flowMode: flowMode,
                            displayCurrency: displayCurrency,
                            languageCode: lang,
                            onFlowModeChanged: overviewCtrl.setFlowMode,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 100,
                          child: CategoryFlowCard(
                            summary: summary,
                            breakdownType: breakdownType,
                            displayCurrency: displayCurrency,
                            languageCode: lang,
                            onBreakdownTypeChanged:
                                overviewCtrl.setBreakdownType,
                            onCategoryTap: (cat) {
                              txCtrl.drillDownCategory(
                                category: cat,
                                type: breakdownType,
                                year: year,
                                month: month,
                              );
                              context.go(AppRoutes.transactions);
                            },
                          ),
                        ),
                      ],
                    )
                  else ...[
                    CashFlowChartCard(
                      summary: summary,
                      flowMode: flowMode,
                      displayCurrency: displayCurrency,
                      languageCode: lang,
                      onFlowModeChanged: overviewCtrl.setFlowMode,
                    ),
                    const SizedBox(height: 16),
                    CategoryFlowCard(
                      summary: summary,
                      breakdownType: breakdownType,
                      displayCurrency: displayCurrency,
                      languageCode: lang,
                      onBreakdownTypeChanged: overviewCtrl.setBreakdownType,
                      onCategoryTap: (cat) {
                        txCtrl.drillDownCategory(
                          category: cat,
                          type: breakdownType,
                          year: year,
                          month: month,
                        );
                        context.go(AppRoutes.transactions);
                      },
                    ),
                  ],
                  const SizedBox(height: 16),

                  // 6. USD Income Conversions Panel
                  UsdConversionsPanel(
                    usdIncomes: summary?.usdIncomes ?? const [],
                    languageCode: lang,
                    onConvertTap: (income) =>
                        ConvertIncomeSheet.show(context, income: income),
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }
}

class _MonthSwitcherBar extends StatelessWidget {
  const _MonthSwitcherBar({
    required this.year,
    required this.month,
    required this.languageCode,
    required this.isCurrentMonth,
    required this.l10n,
    required this.onPrev,
    required this.onNext,
    required this.onJumpCurrent,
    required this.onTapLabel,
  });

  final int year;
  final int month;
  final String languageCode;
  final bool isCurrentMonth;
  final AppLocalizations l10n;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onJumpCurrent;
  final VoidCallback onTapLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final label =
        '${AppFormatters.monthName(month, languageCode: languageCode)} $year';

    return Row(
      children: [
        _CircleStepBtn(
          icon: isRtl ? LucideIcons.chevronRight : LucideIcons.chevronLeft,
          tooltip: l10n.prevMonth,
          onTap: onPrev,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: InkWell(
              onTap: onTapLabel,
              borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: tokens.glassGradientStart,
                  borderRadius:
                      BorderRadius.circular(GlassThemeTokens.pillRadius),
                  border: Border.all(color: tokens.glassBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.calendar,
                      size: 14,
                      color: tokens.primary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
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
          ),
        ),
        if (!isCurrentMonth) ...[
          const SizedBox(width: 6),
          InkWell(
            onTap: onJumpCurrent,
            borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.primarySoft,
                borderRadius:
                    BorderRadius.circular(GlassThemeTokens.pillRadius),
              ),
              child: Text(
                l10n.currentMonthBtn,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.primary,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(width: 8),
        _CircleStepBtn(
          icon: isRtl ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
          tooltip: l10n.nextMonth,
          onTap: onNext,
        ),
      ],
    );
  }
}

class _CircleStepBtn extends StatelessWidget {
  const _CircleStepBtn({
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
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.glassGradientStart,
            border: Border.all(color: tokens.glassBorder),
          ),
          child: Icon(icon, size: 17, color: tokens.textPrimary),
        ),
      ),
    );
  }
}

class _HeroBalanceCard extends StatelessWidget {
  const _HeroBalanceCard({
    required this.summary,
    required this.displayCurrency,
    required this.languageCode,
    required this.l10n,
  });

  final MonthlySummaryEntity? summary;
  final DisplayCurrencyMode displayCurrency;
  final String languageCode;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final incomeUsd = summary?.totalIncomeUSD ?? 0;
    final incomeSyp = (summary?.totalIncomeSYP ?? 0).toDouble();
    final spentUsd = summary?.totalSpentUSD ?? 0;
    final spentSyp = (summary?.totalSpentSYP ?? 0).toDouble();
    final netUsd = summary?.netBalanceUSD ?? 0;
    final netSyp = summary?.netBalanceSYP ?? 0;
    final spentPct = summary?.spentPercentage;
    final count = summary?.totalTransactions ?? 0;

    final incFmt = AppFormatters.formatDualAmounts(
      usd: incomeUsd,
      syp: incomeSyp,
      displayMode: displayCurrency,
      languageCode: languageCode,
    );
    final expFmt = AppFormatters.formatDualAmounts(
      usd: spentUsd,
      syp: spentSyp,
      displayMode: displayCurrency,
      languageCode: languageCode,
    );

    final balSign = netUsd > 0 ? '+' : netUsd < 0 ? '−' : '';
    final balFmt = AppFormatters.formatDualAmounts(
      usd: netUsd.abs(),
      syp: netSyp.abs().toDouble(),
      displayMode: displayCurrency,
      languageCode: languageCode,
    );
    final balColor = netUsd >= 0 ? tokens.textPrimary : tokens.danger;

    return GlassCard(
      padding: const EdgeInsets.all(20),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                l10n.netBalance,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.textMuted,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius:
                      BorderRadius.circular(GlassThemeTokens.pillRadius),
                ),
                child: Text(
                  l10n.entriesCountLabel(count),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LtrNumberText(
            '$balSign${balFmt.primary}',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: balColor,
            ),
          ),
          if (displayCurrency == DisplayCurrencyMode.both) ...[
            const SizedBox(height: 2),
            LtrNumberText(
              '$balSign${balFmt.secondary}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: tokens.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Income vs Spent Split Tiles
          Row(
            children: [
              Expanded(
                child: _MiniFlowTile(
                  label: l10n.totalIncome,
                  icon: LucideIcons.arrowUpRight,
                  accent: tokens.income,
                  bg: tokens.incomeBg,
                  border: tokens.incomeBorder,
                  primary: incFmt.primary,
                  secondary: displayCurrency == DisplayCurrencyMode.both
                      ? incFmt.secondary
                      : '',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniFlowTile(
                  label: l10n.totalSpent,
                  icon: LucideIcons.arrowDownLeft,
                  accent: tokens.expense,
                  bg: tokens.expenseBg,
                  border: tokens.expenseBorder,
                  primary: expFmt.primary,
                  secondary: displayCurrency == DisplayCurrencyMode.both
                      ? expFmt.secondary
                      : '',
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: spentPct != null ? (spentPct / 100).clamp(0.0, 1.0) : 0,
              minHeight: 7,
              backgroundColor: tokens.glassBorderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(
                (spentPct ?? 0) > 100 ? tokens.danger : tokens.primary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            spentPct != null
                ? l10n.incomeVsSpentHint(spentPct.toStringAsFixed(1))
                : l10n.noIncomeRecorded,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniFlowTile extends StatelessWidget {
  const _MiniFlowTile({
    required this.label,
    required this.icon,
    required this.accent,
    required this.bg,
    required this.border,
    required this.primary,
    required this.secondary,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final Color bg;
  final Color border;
  final String primary;
  final String secondary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LtrNumberText(
            primary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          if (secondary.isNotEmpty) ...[
            const SizedBox(height: 2),
            LtrNumberText(
              secondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: tokens.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.plus, size: 16, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: color,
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

class _CashWalletsStrip extends StatelessWidget {
  const _CashWalletsStrip({
    required this.wallet,
    required this.languageCode,
    required this.l10n,
  });

  final CashWalletEntity wallet;
  final String languageCode;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final usdText =
        '${wallet.walletUSD < 0 ? '−' : ''}${AppFormatters.formatUsd(wallet.walletUSD.abs())}';
    final sypText =
        '${wallet.walletSYP < 0 ? '−' : ''}${AppFormatters.formatSyp(wallet.walletSYP.abs(), languageCode: languageCode)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 2, right: 2),
          child: Row(
            children: [
              Icon(LucideIcons.wallet, size: 15, color: tokens.primary),
              const SizedBox(width: 6),
              Text(
                l10n.walletsLabel,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.textMuted,
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(15),
                borderRadius: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.primarySoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'USD',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: tokens.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.usdWalletLabel.replaceAll(':', ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LtrNumberText(
                      usdText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: wallet.walletUSD < 0
                            ? tokens.danger
                            : tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(15),
                borderRadius: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.incomeBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'SYP',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: tokens.income,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.sypWalletLabel.replaceAll(':', ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LtrNumberText(
                      sypText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: wallet.walletSYP < 0
                            ? tokens.danger
                            : tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
