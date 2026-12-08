import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/app_illustration.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Clean, interactive Breakdown Card:
/// - **Expenses**: groups spending by Expense Title (top items)
/// - **Income**: groups income by the 3 Income Categories (Salary, Gift, Other)
/// Tapping any Donut slice highlights it and updates the center readout;
/// tapping any breakdown row filters Transactions directly.
class CategoryFlowCard extends StatefulWidget {
  const CategoryFlowCard({
    required this.summary,
    required this.breakdownType,
    required this.balanceCurrency,
    required this.languageCode,
    required this.onBreakdownTypeChanged,
    required this.onItemTap,
    super.key,
  });

  final MonthlySummaryEntity? summary;
  final TransactionType breakdownType;
  final CurrencyCode balanceCurrency;
  final String languageCode;
  final ValueChanged<TransactionType> onBreakdownTypeChanged;
  final ValueChanged<BreakdownItemEntity> onItemTap;

  @override
  State<CategoryFlowCard> createState() => _CategoryFlowCardState();
}

class _CategoryFlowCardState extends State<CategoryFlowCard> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant CategoryFlowCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.breakdownType != widget.breakdownType ||
        oldWidget.summary?.scope != widget.summary?.scope ||
        oldWidget.summary?.year != widget.summary?.year ||
        oldWidget.summary?.month != widget.summary?.month) {
      _selectedIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final isIncome = widget.breakdownType == TransactionType.income;
    final isSyp = widget.balanceCurrency == CurrencyCode.syp;

    final items = widget.summary == null
        ? const <BreakdownItemEntity>[]
        : (isIncome
            ? widget.summary!.incomeBreakdown
            : widget.summary!.expenseBreakdown);

    final totalUsd = widget.summary == null
        ? 0.0
        : (isIncome
            ? widget.summary!.totalIncomeUSD
            : widget.summary!.totalSpentUSD);

    final totalSyp = widget.summary == null
        ? 0
        : (isIncome
            ? widget.summary!.totalIncomeSYP
            : widget.summary!.totalSpentSYP);

    final safeIdx = _selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < items.length
        ? _selectedIndex
        : null;

    String itemLabel(BreakdownItemEntity item) {
      if (item.category != null) {
        return CategoryStyles.localizedLabel(item.category!, l10n);
      }
      return item.label;
    }

    Color itemColor(BreakdownItemEntity item, int idx) {
      if (item.category != null) {
        return CategoryStyles.of(item.category).color;
      }
      return CategoryStyles.breakdownColorAt(idx);
    }

    // Center readout reflects the tapped slice or the total
    final centerTitle = safeIdx != null
        ? itemLabel(items[safeIdx])
        : (isIncome ? l10n.breakdownIncome : l10n.breakdownExpenses);
    final centerValue = safeIdx != null
        ? AppFormatters.formatAmountForCurrency(
            usd: items[safeIdx].totalUSD,
            syp: items[safeIdx].totalSYP,
            currency: widget.balanceCurrency,
            languageCode: widget.languageCode,
          )
        : AppFormatters.formatAmountForCurrency(
            usd: totalUsd,
            syp: totalSyp,
            currency: widget.balanceCurrency,
            languageCode: widget.languageCode,
          );

    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isIncome ? l10n.incomeSourcesTitle : l10n.topSpendingTitle,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GlassSegmentedControl<TransactionType>(
                selected: widget.breakdownType,
                onChanged: widget.onBreakdownTypeChanged,
                compact: true,
                width: 186,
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
          if (items.isEmpty || totalSyp <= 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIllustration(
                    assetPath: AppAssets.emptyBreakdown,
                    size: 116,
                    haloColor: tokens.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (widget.summary?.scope ?? BalancePeriodScope.month) ==
                            BalancePeriodScope.month
                        ? l10n.noBreakdownData
                        : l10n.noBreakdownDataPeriod,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, color: tokens.textMuted),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final sideBySide = constraints.maxWidth >= 440;
                final donut = RepaintBoundary(
                  child: SizedBox(
                    width: 170,
                    height: 170,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 2.5,
                            centerSpaceRadius: 54,
                            pieTouchData: PieTouchData(
                              touchCallback: (event, response) {
                                if (event is FlTapUpEvent) {
                                  final idx = response
                                      ?.touchedSection?.touchedSectionIndex;
                                  if (idx != null &&
                                      idx >= 0 &&
                                      idx < items.length) {
                                    setState(() {
                                      _selectedIndex =
                                          _selectedIndex == idx ? null : idx;
                                    });
                                  }
                                }
                              },
                            ),
                            sections: List.generate(items.length, (i) {
                              final item = items[i];
                              final color = itemColor(item, i);
                              final val = isSyp
                                  ? item.totalSYP.toDouble()
                                  : item.totalUSD;
                              final isSel = safeIdx == i;
                              final dimmed = safeIdx != null && !isSel;
                              return PieChartSectionData(
                                value: val > 0 ? val : 0.01,
                                color: color.withValues(
                                  alpha: dimmed ? 0.35 : 1.0,
                                ),
                                radius: isSel ? 28 : 22,
                                showTitle: false,
                              );
                            }),
                          ),
                        ),
                        SizedBox(
                          width: 96,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                centerTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: LtrNumberText(
                                  centerValue,
                                  maxLines: 1,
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
                      ],
                    ),
                  ),
                );

                final list = Column(
                  children: List.generate(items.length, (i) {
                    final item = items[i];
                    final pct = totalSyp > 0
                        ? ((item.totalSYP / totalSyp) * 100).round()
                        : 0;
                    final color = itemColor(item, i);
                    final label = itemLabel(item);
                    final isSel = safeIdx == i;
                    final amtText = AppFormatters.formatAmountForCurrency(
                      usd: item.totalUSD,
                      syp: item.totalSYP,
                      currency: widget.balanceCurrency,
                      languageCode: widget.languageCode,
                    );

                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => widget.onItemTap(item),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: isSel
                              ? color.withValues(alpha: 0.12)
                              : tokens.inputFill,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSel
                                ? color.withValues(alpha: 0.45)
                                : tokens.glassBorderSubtle,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                if (item.category != null)
                                  CategoryIconBadge(
                                    category: item.category,
                                    size: 26,
                                    iconSize: 14,
                                  )
                                else
                                  Container(
                                    width: 12,
                                    height: 12,
                                    margin: const EdgeInsetsDirectional.only(
                                      start: 4,
                                      end: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: LtrNumberText(
                                    '$pct%',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: color,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                LtrNumberText(
                                  amtText,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 2),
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
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: (pct / 100).clamp(0.0, 1.0),
                                minHeight: 5.5,
                                backgroundColor: tokens.glassBorderSubtle,
                                valueColor: AlwaysStoppedAnimation<Color>(color),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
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
