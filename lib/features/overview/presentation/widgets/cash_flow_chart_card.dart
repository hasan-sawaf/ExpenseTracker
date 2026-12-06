import 'package:expense_tracker/core/l10n/app_localizations.dart';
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

/// Clean, interactive Cash Flow card with a live selection summary header above
/// the chart (eliminating cramped floating tooltips on mobile screens).
class CashFlowChartCard extends StatefulWidget {
  const CashFlowChartCard({
    required this.summary,
    required this.flowMode,
    required this.balanceCurrency,
    required this.languageCode,
    required this.onFlowModeChanged,
    super.key,
  });

  final MonthlySummaryEntity? summary;
  final CashFlowMode flowMode;
  final CurrencyCode balanceCurrency;
  final String languageCode;
  final ValueChanged<CashFlowMode> onFlowModeChanged;

  @override
  State<CashFlowChartCard> createState() => _CashFlowChartCardState();
}

class _CashFlowChartCardState extends State<CashFlowChartCard> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant CashFlowChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.flowMode != widget.flowMode ||
        oldWidget.summary?.year != widget.summary?.year ||
        oldWidget.summary?.month != widget.summary?.month) {
      _selectedIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final useSyp = widget.balanceCurrency == CurrencyCode.syp;
    final summary = widget.summary;

    final activeDays = summary?.dailyFlow
            .where(
              (d) =>
                  d.incomeSYP > 0 ||
                  d.spentSYP > 0 ||
                  d.incomeUSD > 0 ||
                  d.spentUSD > 0,
            )
            .toList() ??
        const <DailyFlowPointEntity>[];
    final monthlyPoints =
        summary?.monthlyTrend ?? const <MonthlyTrendPointEntity>[];

    final hasData = widget.flowMode == CashFlowMode.daily
        ? activeDays.isNotEmpty
        : monthlyPoints.any(
            (m) =>
                m.incomeSYP > 0 ||
                m.spentSYP > 0 ||
                m.incomeUSD > 0 ||
                m.spentUSD > 0,
          );

    // Clamp selected index safely if underlying list shrunk
    final maxLen = widget.flowMode == CashFlowMode.daily
        ? activeDays.length
        : monthlyPoints.length;
    final safeIdx =
        _selectedIndex != null && _selectedIndex! >= 0 && _selectedIndex! < maxLen
            ? _selectedIndex
            : null;

    // Resolve live selection header metrics
    String? selectedTitle;
    double selIncUsd = summary?.totalIncomeUSD ?? 0;
    int selIncSyp = summary?.totalIncomeSYP ?? 0;
    double selExpUsd = summary?.totalSpentUSD ?? 0;
    int selExpSyp = summary?.totalSpentSYP ?? 0;

    if (safeIdx != null) {
      if (widget.flowMode == CashFlowMode.daily) {
        final d = activeDays[safeIdx];
        selectedTitle = l10n.dayShortLabel(d.day);
        selIncUsd = d.incomeUSD;
        selIncSyp = d.incomeSYP;
        selExpUsd = d.spentUSD;
        selExpSyp = d.spentSYP;
      } else {
        final m = monthlyPoints[safeIdx];
        selectedTitle =
            '${AppFormatters.monthShortName(m.month, languageCode: widget.languageCode)} ${m.year}';
        selIncUsd = m.incomeUSD;
        selIncSyp = m.incomeSYP;
        selExpUsd = m.spentUSD;
        selExpSyp = m.spentSYP;
      }
    }

    final incText = AppFormatters.formatAmountForCurrency(
      usd: selIncUsd,
      syp: selIncSyp,
      currency: widget.balanceCurrency,
      languageCode: widget.languageCode,
    );
    final expText = AppFormatters.formatAmountForCurrency(
      usd: selExpUsd,
      syp: selExpSyp,
      currency: widget.balanceCurrency,
      languageCode: widget.languageCode,
    );

    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header + Clean Mode Toggle
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.cashFlowTitle,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GlassSegmentedControl<CashFlowMode>(
                selected: widget.flowMode,
                onChanged: widget.onFlowModeChanged,
                segments: [
                  GlassSegment(
                    value: CashFlowMode.daily,
                    label: l10n.flowDaily,
                  ),
                  GlassSegment(
                    value: CashFlowMode.monthly,
                    label: l10n.flowMonthly,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Live Tapped-Period Summary Strip (always crisp and readable!)
          if (hasData) ...[
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: safeIdx != null ? tokens.primarySoft : tokens.inputFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: safeIdx != null
                      ? tokens.primary.withValues(alpha: 0.35)
                      : tokens.glassBorderSubtle,
                ),
              ),
              child: Row(
                children: [
                  if (selectedTitle != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        selectedTitle,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        _InlineLegendValue(
                          color: tokens.income,
                          label: l10n.flowIncomeLegend,
                          value: incText,
                        ),
                        _InlineLegendValue(
                          color: tokens.expense,
                          label: l10n.flowSpentLegend,
                          value: expText,
                        ),
                      ],
                    ),
                  ),
                  if (safeIdx != null)
                    GestureDetector(
                      onTap: () => setState(() => _selectedIndex = null),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          LucideIcons.x,
                          size: 14,
                          color: tokens.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Chart Area
          SizedBox(
            height: 215,
            child: RepaintBoundary(
              child: !hasData
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.chartColumn,
                            size: 32,
                            color: tokens.hintColor.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.noChartData,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _InteractiveBarChart(
                      entries: widget.flowMode == CashFlowMode.daily
                          ? activeDays
                              .map(
                                (d) => _BarEntry(
                                  label: '${d.day}',
                                  income: useSyp
                                      ? d.incomeSYP.toDouble()
                                      : d.incomeUSD,
                                  spent: useSyp
                                      ? d.spentSYP.toDouble()
                                      : d.spentUSD,
                                ),
                              )
                              .toList()
                          : monthlyPoints
                              .map(
                                (m) => _BarEntry(
                                  label: AppFormatters.monthShortName(
                                    m.month,
                                    languageCode: widget.languageCode,
                                  ),
                                  income: useSyp
                                      ? m.incomeSYP.toDouble()
                                      : m.incomeUSD,
                                  spent: useSyp
                                      ? m.spentSYP.toDouble()
                                      : m.spentUSD,
                                ),
                              )
                              .toList(),
                      useSyp: useSyp,
                      selectedIndex: safeIdx,
                      onSelect: (idx) {
                        setState(() {
                          _selectedIndex = _selectedIndex == idx ? null : idx;
                        });
                      },
                    ),
            ),
          ),

          if (hasData && safeIdx == null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.tapChartHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                color: tokens.hintColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BarEntry {
  const _BarEntry({
    required this.label,
    required this.income,
    required this.spent,
  });

  final String label;
  final double income;
  final double spent;
}

class _InteractiveBarChart extends StatelessWidget {
  const _InteractiveBarChart({
    required this.entries,
    required this.useSyp,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<_BarEntry> entries;
  final bool useSyp;
  final int? selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final barWidth = entries.length <= 6
        ? 14.0
        : entries.length <= 12
            ? 10.0
            : 6.5;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: tokens.glassBorderSubtle,
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= entries.length) {
                  return const SizedBox.shrink();
                }
                final isSel = selectedIndex == idx;
                return Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Text(
                    entries[idx].label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                      color: isSel ? tokens.primary : tokens.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (val, _) => Text(
                AppFormatters.formatCompactAxis(val, isSyp: useSyp),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.textMuted,
                ),
              ),
            ),
          ),
        ),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => Colors.transparent,
            tooltipPadding: EdgeInsets.zero,
            tooltipMargin: 0,
            getTooltipItem: (_, _, _, _) => null,
          ),
          touchCallback: (event, response) {
            if (event is FlTapUpEvent && response?.spot != null) {
              onSelect(response!.spot!.touchedBarGroupIndex);
            }
          },
        ),
        barGroups: List.generate(entries.length, (i) {
          final e = entries[i];
          final dimmed = selectedIndex != null && selectedIndex != i;
          return BarChartGroupData(
            x: i,
            barsSpace: 3,
            barRods: [
              BarChartRodData(
                toY: e.income,
                color: tokens.income.withValues(alpha: dimmed ? 0.32 : 0.92),
                width: barWidth,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
              BarChartRodData(
                toY: e.spent,
                color: tokens.expense.withValues(alpha: dimmed ? 0.32 : 0.92),
                width: barWidth,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _InlineLegendValue extends StatelessWidget {
  const _InlineLegendValue({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$label ',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: context.glass.textMuted,
          ),
        ),
        LtrNumberText(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
