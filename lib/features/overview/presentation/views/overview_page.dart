import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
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

/// Page 1: Monthly Overview, 4 KPI Glass Cards, Cash Flow Chart, Category Donut
/// with drill-down, and USD Income Conversions panel.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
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

      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final kpiCols = width >= AppConstants.tabletGridBreakpoint
              ? 4
              : width >= AppConstants.mobileSingleColBreakpoint
                  ? 2
                  : 1;
          final chartsSideBySide = width >= AppConstants.tabletGridBreakpoint;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 104),
                children: [
                  // Header Row: Title + Count Badge + Quick Add + Month Navigator
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.monthlyOverview,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textPrimary,
                                ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.glassSoft,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: tokens.glassBorder),
                            ),
                            child: LtrNumberText(
                              '${summary?.totalTransactions ?? 0}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: tokens.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          GlassPillButton(
                            label: l10n.quickAddExpense,
                            icon: LucideIcons.plus,
                            tintColor: tokens.expense,
                            onTap: () {
                              formCtrl.prepareQuickAdd(TransactionType.expense);
                              context.go(AppRoutes.add);
                            },
                          ),
                          GlassPillButton(
                            label: l10n.quickAddIncome,
                            icon: LucideIcons.plus,
                            tintColor: tokens.income,
                            onTap: () {
                              formCtrl.prepareQuickAdd(TransactionType.income);
                              context.go(AppRoutes.add);
                            },
                          ),
                          _MonthNavigator(
                            year: year,
                            month: month,
                            languageCode: lang,
                            l10n: l10n,
                            onPrev: overviewCtrl.previousMonth,
                            onNext: overviewCtrl.nextMonth,
                            onSelectMonth: (m) =>
                                overviewCtrl.selectMonth(year, m),
                            onSelectYear: (y) =>
                                overviewCtrl.selectMonth(y, month),
                            onCurrent: overviewCtrl.jumpToCurrentMonth,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 4 Liquid Glass KPI Cards
                  _KpiGrid(
                    columns: kpiCols,
                    summary: summary,
                    displayCurrency: displayCurrency,
                    languageCode: lang,
                    l10n: l10n,
                  ),
                  const SizedBox(height: 16),

                  // Flow Charts Row (Cash Flow + Category Donut)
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

                  // USD Income Conversions Overview Panel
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

class _MonthNavigator extends StatelessWidget {
  const _MonthNavigator({
    required this.year,
    required this.month,
    required this.languageCode,
    required this.l10n,
    required this.onPrev,
    required this.onNext,
    required this.onSelectMonth,
    required this.onSelectYear,
    required this.onCurrent,
  });

  final int year;
  final int month;
  final String languageCode;
  final AppLocalizations l10n;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<int> onSelectMonth;
  final ValueChanged<int> onSelectYear;
  final VoidCallback onCurrent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CircleNavBtn(
          icon: isRtl ? LucideIcons.chevronRight : LucideIcons.chevronLeft,
          tooltip: l10n.prevMonth,
          onTap: onPrev,
        ),
        const SizedBox(width: 6),
        PopupMenuButton<int>(
          initialValue: month,
          onSelected: onSelectMonth,
          itemBuilder: (_) => List.generate(
            12,
            (i) => PopupMenuItem(
              value: i + 1,
              child: Text(
                AppFormatters.monthName(i + 1, languageCode: languageCode),
              ),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: tokens.glassSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: tokens.glassBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppFormatters.monthName(month, languageCode: languageCode),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(LucideIcons.chevronDown, size: 13, color: tokens.textMuted),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        PopupMenuButton<int>(
          initialValue: year,
          onSelected: onSelectYear,
          itemBuilder: (_) => List.generate(
            10,
            (i) {
              final y = DateTime.now().year - 5 + i;
              return PopupMenuItem(value: y, child: Text('$y'));
            },
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: tokens.glassSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: tokens.glassBorder),
            ),
            child: LtrNumberText(
              '$year',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        _CircleNavBtn(
          icon: isRtl ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
          tooltip: l10n.nextMonth,
          onTap: onNext,
        ),
        const SizedBox(width: 6),
        GlassPillButton(
          label: l10n.currentMonthBtn,
          compact: true,
          onTap: onCurrent,
        ),
      ],
    );
  }
}

class _CircleNavBtn extends StatelessWidget {
  const _CircleNavBtn({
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
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.glassSoft,
            border: Border.all(color: tokens.glassBorder),
          ),
          child: Icon(icon, size: 16, color: tokens.textPrimary),
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({
    required this.columns,
    required this.summary,
    required this.displayCurrency,
    required this.languageCode,
    required this.l10n,
  });

  final int columns;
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
    final wallet = summary?.wallet ?? CashWalletEntity.empty;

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

    final cards = [
      // 1. Total Income
      GlassCard(
        padding: const EdgeInsets.all(16),
        gradientColors: [tokens.incomeBg, tokens.glassGradientEnd],
        borderColor: tokens.incomeBorder,
        child: _KpiMetricContent(
          label: l10n.totalIncome,
          icon: LucideIcons.arrowUp,
          accentColor: tokens.income,
          primaryValue: incFmt.primary,
          secondaryValue:
              displayCurrency == DisplayCurrencyMode.both ? incFmt.secondary : '',
        ),
      ),

      // 2. Total Spent
      GlassCard(
        padding: const EdgeInsets.all(16),
        gradientColors: [tokens.expenseBg, tokens.glassGradientEnd],
        borderColor: tokens.expenseBorder,
        child: _KpiMetricContent(
          label: l10n.totalSpent,
          icon: LucideIcons.arrowDown,
          accentColor: tokens.expense,
          primaryValue: expFmt.primary,
          secondaryValue:
              displayCurrency == DisplayCurrencyMode.both ? expFmt.secondary : '',
        ),
      ),

      // 3. Net Balance + Spent Ratio Bar
      GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _KpiMetricContent(
              label: l10n.netBalance,
              icon: LucideIcons.trendingUp,
              accentColor: netUsd >= 0 ? tokens.primary : tokens.danger,
              primaryValue: '$balSign${balFmt.primary}',
              secondaryValue: displayCurrency == DisplayCurrencyMode.both
                  ? '$balSign${balFmt.secondary}'
                  : '',
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: spentPct != null ? (spentPct / 100).clamp(0.0, 1.0) : 0,
                minHeight: 6,
                backgroundColor: tokens.glassBorderSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(
                  (spentPct ?? 0) > 100 ? tokens.danger : tokens.primary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              spentPct != null
                  ? l10n.incomeVsSpentHint(spentPct.toStringAsFixed(1))
                  : l10n.noIncomeRecorded,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: tokens.textMuted,
              ),
            ),
          ],
        ),
      ),

      // 4. Physical Cash Wallets (USD Cash & SYP Cash)
      GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.walletsLabel,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tokens.textMuted,
                  ),
                ),
                _KpiIconBadge(
                  icon: LucideIcons.wallet,
                  color: const Color(0xFF0284C7),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.usdWalletLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.textMuted,
                  ),
                ),
                LtrNumberText(
                  '${wallet.walletUSD < 0 ? '−' : ''}${AppFormatters.formatUsd(wallet.walletUSD.abs())}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.sypWalletLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.textMuted,
                  ),
                ),
                LtrNumberText(
                  '${wallet.walletSYP < 0 ? '−' : ''}${AppFormatters.formatSyp(wallet.walletSYP.abs(), languageCode: languageCode)}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final itemWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map((c) => SizedBox(width: itemWidth, child: c))
              .toList(),
        );
      },
    );
  }
}

class _KpiMetricContent extends StatelessWidget {
  const _KpiMetricContent({
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.primaryValue,
    required this.secondaryValue,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final String primaryValue;
  final String secondaryValue;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.textMuted,
                ),
              ),
            ),
            _KpiIconBadge(icon: icon, color: accentColor),
          ],
        ),
        const SizedBox(height: 8),
        LtrNumberText(
          primaryValue,
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: accentColor,
            letterSpacing: -0.4,
          ),
        ),
        if (secondaryValue.isNotEmpty) ...[
          const SizedBox(height: 2),
          LtrNumberText(
            secondaryValue,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: tokens.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _KpiIconBadge extends StatelessWidget {
  const _KpiIconBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }
}
