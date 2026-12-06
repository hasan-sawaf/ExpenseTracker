import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

/// Interactive Cash Flow chart using `fl_chart`:
/// - Daily mode: Smooth dual-area gradient lines (Income & Spent) + dashed Net line
/// - 6-Month Trend mode: Grouped rounded bars (Income & Spent)
class CashFlowChartCard extends StatelessWidget {
  const CashFlowChartCard({
    required this.summary,
    required this.flowMode,
    required this.displayCurrency,
    required this.languageCode,
    required this.onFlowModeChanged,
    super.key,
  });

  final MonthlySummaryEntity? summary;
  final CashFlowMode flowMode;
  final DisplayCurrencyMode displayCurrency;
  final String languageCode;
  final ValueChanged<CashFlowMode> onFlowModeChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final useSyp = displayCurrency == DisplayCurrencyMode.syp;

    final hasData = summary != null &&
        (flowMode == CashFlowMode.daily
            ? summary!.dailyFlow.any((d) => d.incomeUSD > 0 || d.spentUSD > 0)
            : summary!.monthlyTrend
                .any((m) => m.incomeUSD > 0 || m.spentUSD > 0));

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
                l10n.cashFlowTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
              ),
              GlassSegmentedControl<CashFlowMode>(
                selected: flowMode,
                onChanged: onFlowModeChanged,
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
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _LegendDot(color: tokens.income, label: l10n.flowIncomeLegend),
              const SizedBox(width: 12),
              _LegendDot(color: tokens.expense, label: l10n.flowSpentLegend),
              if (flowMode == CashFlowMode.daily) ...[
                const SizedBox(width: 12),
                _LegendDot(color: tokens.primary, label: l10n.flowNetLabel),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 250,
            child: RepaintBoundary(
              child: !hasData
                  ? Center(
                      child: Text(
                        l10n.noChartData,
                        style: TextStyle(color: tokens.textMuted),
                      ),
                    )
                  : flowMode == CashFlowMode.daily
                      ? _DailyAreaLineChart(
                          points: summary!.dailyFlow,
                          useSyp: useSyp,
                          displayCurrency: displayCurrency,
                          languageCode: languageCode,
                          l10n: l10n,
                        )
                      : _MonthlyGroupedBarChart(
                          points: summary!.monthlyTrend,
                          useSyp: useSyp,
                          displayCurrency: displayCurrency,
                          languageCode: languageCode,
                          l10n: l10n,
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyAreaLineChart extends StatelessWidget {
  const _DailyAreaLineChart({
    required this.points,
    required this.useSyp,
    required this.displayCurrency,
    required this.languageCode,
    required this.l10n,
  });

  final List<DailyFlowPointEntity> points;
  final bool useSyp;
  final DisplayCurrencyMode displayCurrency;
  final String languageCode;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final incomeSpots = <FlSpot>[];
    final spentSpots = <FlSpot>[];
    final netSpots = <FlSpot>[];

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final x = p.day.toDouble();
      incomeSpots.add(FlSpot(x, useSyp ? p.incomeSYP.toDouble() : p.incomeUSD));
      spentSpots.add(FlSpot(x, useSyp ? p.spentSYP.toDouble() : p.spentUSD));
      netSpots.add(FlSpot(x, useSyp ? p.netSYP.toDouble() : p.netUSD));
    }

    return LineChart(
      LineChartData(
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
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: (points.length / 6).ceilToDouble().clamp(1, 10),
              getTitlesWidget: (val, _) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  val.toInt().toString(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: tokens.textMuted,
                  ),
                ),
              ),
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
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
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => const Color(0xEB0F172A),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = (spot.x.toInt() - 1).clamp(0, points.length - 1);
                final p = points[idx];
                if (spot.barIndex == 0) {
                  return LineTooltipItem(
                    '${l10n.flowIncomeLegend}: ${_fmtVal(p.incomeUSD, p.incomeSYP)}',
                    const TextStyle(
                      color: Color(0xFF34D399),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }
                if (spot.barIndex == 1) {
                  return LineTooltipItem(
                    '${l10n.flowSpentLegend}: ${_fmtVal(p.spentUSD, p.spentSYP)}',
                    const TextStyle(
                      color: Color(0xFFFB7185),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }
                return LineTooltipItem(
                  '${l10n.flowNetLabel}: ${_fmtVal(p.netUSD, p.netSYP)}',
                  const TextStyle(
                    color: Color(0xFF93C5FD),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: incomeSpots,
            isCurved: true,
            curveSmoothness: 0.35,
            color: const Color(0xFF059669),
            barWidth: 2.5,
            dotData: FlDotData(
              show: true,
              checkToShowDot: (spot, _) => spot.y > 0,
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                radius: 3.5,
                color: const Color(0xFF059669),
                strokeWidth: 0,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF059669).withValues(alpha: 0.24),
                  const Color(0xFF059669).withValues(alpha: 0.01),
                ],
              ),
            ),
          ),
          LineChartBarData(
            spots: spentSpots,
            isCurved: true,
            curveSmoothness: 0.35,
            color: const Color(0xFFE11D48),
            barWidth: 2.5,
            dotData: FlDotData(
              show: true,
              checkToShowDot: (spot, _) => spot.y > 0,
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                radius: 3.5,
                color: const Color(0xFFE11D48),
                strokeWidth: 0,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFFE11D48).withValues(alpha: 0.22),
                  const Color(0xFFE11D48).withValues(alpha: 0.01),
                ],
              ),
            ),
          ),
          LineChartBarData(
            spots: netSpots,
            isCurved: true,
            curveSmoothness: 0.35,
            color: const Color(0xFF2563EB),
            barWidth: 2,
            dashArray: const [5, 4],
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  String _fmtVal(double usd, int syp) {
    if (displayCurrency == DisplayCurrencyMode.syp) {
      return AppFormatters.formatSyp(syp, languageCode: languageCode);
    }
    return AppFormatters.formatUsd(usd);
  }
}

class _MonthlyGroupedBarChart extends StatelessWidget {
  const _MonthlyGroupedBarChart({
    required this.points,
    required this.useSyp,
    required this.displayCurrency,
    required this.languageCode,
    required this.l10n,
  });

  final List<MonthlyTrendPointEntity> points;
  final bool useSyp;
  final DisplayCurrencyMode displayCurrency;
  final String languageCode;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    return BarChart(
      BarChartData(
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
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                final m = points[idx];
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    AppFormatters.monthShortName(
                      m.month,
                      languageCode: languageCode,
                    ),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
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
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => const Color(0xEB0F172A),
            getTooltipItem: (group, _, rod, rodIdx) {
              final p = points[group.x];
              final label = rodIdx == 0
                  ? l10n.flowIncomeLegend
                  : l10n.flowSpentLegend;
              final formatted = useSyp
                  ? AppFormatters.formatSyp(
                      rodIdx == 0 ? p.incomeSYP : p.spentSYP,
                      languageCode: languageCode,
                    )
                  : AppFormatters.formatUsd(
                      rodIdx == 0 ? p.incomeUSD : p.spentUSD,
                    );
              return BarTooltipItem(
                '$label: $formatted',
                TextStyle(
                  color: rodIdx == 0
                      ? const Color(0xFF34D399)
                      : const Color(0xFFFB7185),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
        barGroups: List.generate(points.length, (i) {
          final m = points[i];
          return BarChartGroupData(
            x: i,
            barsSpace: 4,
            barRods: [
              BarChartRodData(
                toY: useSyp ? m.incomeSYP.toDouble() : m.incomeUSD,
                color: const Color(0xD9059669),
                width: 14,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
              BarChartRodData(
                toY: useSyp ? m.spentSYP.toDouble() : m.spentUSD,
                color: const Color(0xD9E11D48),
                width: 14,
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

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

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
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: context.glass.textMuted,
          ),
        ),
      ],
    );
  }
}
