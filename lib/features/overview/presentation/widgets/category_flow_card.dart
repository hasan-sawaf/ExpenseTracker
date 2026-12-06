import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Category Breakdown Donut (`fl_chart` `PieChart`) + clickable drill-down progress rows.
class CategoryFlowCard extends StatelessWidget {
  const CategoryFlowCard({
    required this.summary,
    required this.breakdownType,
    required this.displayCurrency,
    required this.languageCode,
    required this.onBreakdownTypeChanged,
    required this.onCategoryTap,
    super.key,
  });

  final MonthlySummaryEntity? summary;
  final TransactionType breakdownType;
  final DisplayCurrencyMode displayCurrency;
  final String languageCode;
  final ValueChanged<TransactionType> onBreakdownTypeChanged;
  final ValueChanged<TransactionCategory> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;

    final items = summary == null
        ? const <CategoryTotalEntity>[]
        : (breakdownType == TransactionType.income
            ? summary!.incomeByCategory
            : summary!.expenseByCategory);

    final totalUsd = summary == null
        ? 0.0
        : (breakdownType == TransactionType.income
            ? summary!.totalIncomeUSD
            : summary!.totalSpentUSD);

    final totalSyp = summary == null
        ? 0
        : (breakdownType == TransactionType.income
            ? summary!.totalIncomeSYP
            : summary!.totalSpentSYP);

    final centerText = displayCurrency == DisplayCurrencyMode.syp
        ? AppFormatters.formatCompactAxis(totalSyp.toDouble(), isSyp: true)
        : AppFormatters.formatUsd(totalUsd);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.categoryFlowTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
              ),
              GlassSegmentedControl<TransactionType>(
                selected: breakdownType,
                onChanged: onBreakdownTypeChanged,
                segments: [
                  GlassSegment(
                    value: TransactionType.expense,
                    label: l10n.breakdownExpenses,
                  ),
                  GlassSegment(
                    value: TransactionType.income,
                    label: l10n.breakdownIncome,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty || totalUsd <= 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                l10n.noBreakdownData,
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.textMuted),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final sideBySide = constraints.maxWidth >= 420;
                final donut = RepaintBoundary(
                  child: SizedBox(
                    width: 154,
                    height: 154,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 50,
                            sections: items.map((item) {
                              final style = CategoryStyles.of(item.category);
                              final val = displayCurrency ==
                                      DisplayCurrencyMode.syp
                                  ? item.totalSYP.toDouble()
                                  : item.totalUSD;
                              return PieChartSectionData(
                                value: val,
                                color: style.color,
                                radius: 22,
                                showTitle: false,
                              );
                            }).toList(),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: LtrNumberText(
                            centerText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );

                final list = Column(
                  children: items.map((item) {
                    final pct = totalUsd > 0
                        ? ((item.totalUSD / totalUsd) * 100).round()
                        : 0;
                    final style = CategoryStyles.of(item.category);
                    final label =
                        CategoryStyles.localizedLabel(item.category, l10n);
                    final dual = AppFormatters.formatDualAmounts(
                      usd: item.totalUSD,
                      syp: item.totalSYP.toDouble(),
                      displayMode: displayCurrency,
                      languageCode: languageCode,
                    );
                    final amtText = displayCurrency == DisplayCurrencyMode.both
                        ? '${dual.primary} (${dual.secondary})'
                        : dual.primary;

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onCategoryTap(item.category),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CategoryIconBadge(
                                  category: item.category,
                                  size: 24,
                                  iconSize: 13,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '$label · $pct%',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                LtrNumberText(
                                  amtText,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Directionality.of(context) ==
                                          TextDirection.rtl
                                      ? LucideIcons.chevronLeft
                                      : LucideIcons.chevronRight,
                                  size: 14,
                                  color: tokens.hintColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: (pct / 100).clamp(0.0, 1.0),
                                minHeight: 7,
                                backgroundColor: tokens.glassBorderSubtle,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(style.color),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );

                if (sideBySide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      donut,
                      const SizedBox(width: 18),
                      Expanded(child: list),
                    ],
                  );
                }

                return Column(
                  children: [
                    donut,
                    const SizedBox(height: 16),
                    list,
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
