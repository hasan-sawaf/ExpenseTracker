import 'dart:math' as math;

import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/app_illustration.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';

/// Fluid `CustomPaint` Cubic Bézier Area Chart for dual-series (Income & Expense)
/// Cash Flow analytics styled for ExpenseTracker's Liquid Glass theme:
/// - `0.5px` horizontal hairline grid guides (no clunky axis clutter)
/// - Silky S-curve cubic Bézier lines with soft vertical gradient area fills
/// - Vertical dashed hairline drop indicator + glowing halo anchor dot
/// - Floating pill data tag + interactive tap/scrub timeline labels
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
  static const double _horizontalPad = 8.0;

  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant CashFlowChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.flowMode != widget.flowMode ||
        oldWidget.summary?.scope != widget.summary?.scope ||
        oldWidget.summary?.year != widget.summary?.year ||
        oldWidget.summary?.month != widget.summary?.month) {
      _selectedIndex = null;
    }
  }

  int _defaultActiveIndex(List<_FlowPoint> points) {
    for (var i = points.length - 1; i >= 0; i--) {
      if (points[i].hasActivity) return i;
    }
    return math.max(0, points.length - 1);
  }

  void _handleTouch(
    double localX,
    double width,
    int pointCount,
    bool isRtl,
  ) {
    if (pointCount < 2 || width <= _horizontalPad * 2) return;
    final usableWidth = width - (_horizontalPad * 2);
    final clampedX = (localX - _horizontalPad).clamp(0.0, usableWidth);
    final effectiveX = isRtl ? (usableWidth - clampedX) : clampedX;
    final step = usableWidth / (pointCount - 1);
    final idx = (effectiveX / step).round().clamp(0, pointCount - 1);
    if (idx != _selectedIndex) {
      setState(() => _selectedIndex = idx);
    }
  }

  List<int> _visibleLabelIndices(int count, bool isDaily) {
    if (count <= 0) return const [];
    if (count <= 7) {
      return List<int>.generate(count, (i) => i);
    }
    // 6–7 evenly spaced clean timeline markers for Daily (28–31d) or 12-Month views
    final result = <int>[0];
    final step = isDaily ? 5 : math.max(2, (count / 6).round());
    final minTailGap = isDaily ? 3 : 2;
    for (var i = step; i < count - 1; i += step) {
      if ((count - 1) - i >= minTailGap) {
        result.add(i);
      }
    }
    result.add(count - 1);
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final useSyp = widget.balanceCurrency == CurrencyCode.syp;
    final summary = widget.summary;
    final scope = summary?.scope ?? BalancePeriodScope.month;
    final isMonthScope = scope == BalancePeriodScope.month;
    final isDaily = isMonthScope && widget.flowMode == CashFlowMode.daily;

    final dailyPoints = summary?.dailyFlow ?? const <DailyFlowPointEntity>[];
    final monthlyPoints =
        summary?.monthlyTrend ?? const <MonthlyTrendPointEntity>[];

    final points = isDaily
        ? dailyPoints
            .map(
              (d) => _FlowPoint(
                shortLabel: '${d.day}',
                fullLabel: l10n.dayShortLabel(d.day),
                incomeUsd: d.incomeUSD,
                spentUsd: d.spentUSD,
                incomeSyp: d.incomeSYP,
                spentSyp: d.spentSYP,
              ),
            )
            .toList()
        : monthlyPoints
            .map(
              (m) => _FlowPoint(
                shortLabel: AppFormatters.monthShortName(
                  m.month,
                  languageCode: widget.languageCode,
                ),
                fullLabel:
                    '${AppFormatters.monthShortName(m.month, languageCode: widget.languageCode)} ${m.year}',
                incomeUsd: m.incomeUSD,
                spentUsd: m.spentUSD,
                incomeSyp: m.incomeSYP,
                spentSyp: m.spentSYP,
              ),
            )
            .toList();

    final hasData = points.any((p) => p.hasActivity);
    final activeIndex = points.isEmpty
        ? 0
        : (_selectedIndex != null &&
                _selectedIndex! >= 0 &&
                _selectedIndex! < points.length)
            ? _selectedIndex!
            : _defaultActiveIndex(points);

    final activePoint = points.isEmpty ? null : points[activeIndex];
    final incText = activePoint == null
        ? ''
        : AppFormatters.formatAmountForCurrency(
            usd: activePoint.incomeUsd,
            syp: activePoint.incomeSyp,
            currency: widget.balanceCurrency,
            languageCode: widget.languageCode,
          );
    final expText = activePoint == null
        ? ''
        : AppFormatters.formatAmountForCurrency(
            usd: activePoint.spentUsd,
            syp: activePoint.spentSyp,
            currency: widget.balanceCurrency,
            languageCode: widget.languageCode,
          );

    final labelIndices = _visibleLabelIndices(points.length, isDaily);

    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header + Full-Width Daily / 6-Month Segmented Switch so complete
          // labels ("Daily (This Month)" / "6-Month Trend" & Arabic equivalents)
          // are always clearly visible without truncation.
          LayoutBuilder(
            builder: (context, headerConstraints) {
              final sideBySide = headerConstraints.maxWidth >= 520;
              final titleWidget = Text(
                l10n.cashFlowTitle,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              );

              if (!isMonthScope) {
                final scopeBadgeLabel = scope == BalancePeriodScope.year
                    ? '${summary?.year ?? DateTime.now().toUtc().year}'
                    : l10n.scopeAllTime;
                return Row(
                  children: [
                    Expanded(child: titleWidget),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.primarySoft,
                        borderRadius: BorderRadius.circular(
                          GlassThemeTokens.pillRadius,
                        ),
                      ),
                      child: scope == BalancePeriodScope.year
                          ? LtrNumberText(
                              scopeBadgeLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: tokens.primary,
                              ),
                            )
                          : Text(
                              scopeBadgeLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: tokens.primary,
                              ),
                            ),
                    ),
                  ],
                );
              }

              final switchWidget = GlassSegmentedControl<CashFlowMode>(
                selected: widget.flowMode,
                onChanged: widget.onFlowModeChanged,
                expand: !sideBySide,
                compact: sideBySide,
                width: sideBySide ? 300 : null,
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
              );

              if (sideBySide) {
                return Row(
                  children: [
                    Expanded(child: titleWidget),
                    const SizedBox(width: 12),
                    switchWidget,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  titleWidget,
                  const SizedBox(height: 12),
                  switchWidget,
                ],
              );
            },
          ),
          const SizedBox(height: 14),

          if (!hasData || activePoint == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIllustration(
                    assetPath: AppAssets.emptyCashFlow,
                    size: 112,
                    haloColor: tokens.income,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.noChartData,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            // Floating legend & active-period pill tag row
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Subtle Legend Dots on Start
                _CompactLegendDot(
                  color: tokens.income,
                  label: l10n.flowIncomeLegend,
                ),
                const SizedBox(width: 10),
                _CompactLegendDot(
                  color: tokens.expense,
                  label: l10n.flowSpentLegend,
                ),
                const SizedBox(width: 10),
                // Active Period Floating Pill Badge on End
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.primary,
                        borderRadius: BorderRadius.circular(9999),
                        boxShadow: [
                          BoxShadow(
                            color: tokens.primary.withValues(alpha: 0.22),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${activePoint.fullLabel}:',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 6),
                            LtrNumberText(
                              '+$incText',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF6EE7B7),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 5),
                              child: Text(
                                '·',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                            LtrNumberText(
                              '−$expText',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFFDA4AF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Fluid CustomPaint Cubic Bézier Area Canvas
            SizedBox(
              height: 142,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => _handleTouch(
                      d.localPosition.dx,
                      width,
                      points.length,
                      isRtl,
                    ),
                    onPanDown: (d) => _handleTouch(
                      d.localPosition.dx,
                      width,
                      points.length,
                      isRtl,
                    ),
                    onPanUpdate: (d) => _handleTouch(
                      d.localPosition.dx,
                      width,
                      points.length,
                      isRtl,
                    ),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: Size(width, 142),
                        painter: _CashFlowBezierPainter(
                          points: points,
                          useSyp: useSyp,
                          isDaily: isDaily,
                          incomeColor: tokens.income,
                          expenseColor: tokens.expense,
                          indicatorColor: tokens.primary,
                          gridColor: tokens.glassBorderSubtle,
                          selectedIndex: activeIndex,
                          isRtl: isRtl,
                          horizontalPad: _horizontalPad,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // Clean Tappable Timeline Axis Labels
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: labelIndices.map((idx) {
                  final pt = points[idx];
                  final isCurrent = idx == activeIndex;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selectedIndex = idx),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 2,
                      ),
                      child: Text(
                        pt.shortLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w500,
                          color: isCurrent
                              ? tokens.textPrimary
                              : tokens.textMuted,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FlowPoint {
  const _FlowPoint({
    required this.shortLabel,
    required this.fullLabel,
    required this.incomeUsd,
    required this.spentUsd,
    required this.incomeSyp,
    required this.spentSyp,
  });

  final String shortLabel;
  final String fullLabel;
  final double incomeUsd;
  final double spentUsd;
  final int incomeSyp;
  final int spentSyp;

  bool get hasActivity =>
      incomeSyp > 0 || spentSyp > 0 || incomeUsd > 0 || spentUsd > 0;

  double incomeVal(bool useSyp) => useSyp ? incomeSyp.toDouble() : incomeUsd;
  double spentVal(bool useSyp) => useSyp ? spentSyp.toDouble() : spentUsd;
}

class _CashFlowBezierPainter extends CustomPainter {
  const _CashFlowBezierPainter({
    required this.points,
    required this.useSyp,
    required this.isDaily,
    required this.incomeColor,
    required this.expenseColor,
    required this.indicatorColor,
    required this.gridColor,
    required this.selectedIndex,
    required this.isRtl,
    required this.horizontalPad,
  });

  final List<_FlowPoint> points;
  final bool useSyp;
  final bool isDaily;
  final Color incomeColor;
  final Color expenseColor;
  final Color indicatorColor;
  final Color gridColor;
  final int selectedIndex;
  final bool isRtl;
  final double horizontalPad;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    // 1. Minimalist 0.5px horizontal hairline grid guides (20%, 55%, 90%)
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.7
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(0, size.height * 0.16),
      Offset(size.width, size.height * 0.16),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.54),
      Offset(size.width, size.height * 0.54),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.92),
      Offset(size.width, size.height * 0.92),
      gridPaint,
    );

    // 2. Compute shared peak scale across both Income & Expense
    double maxVal = 0.0;
    for (final p in points) {
      final inc = p.incomeVal(useSyp);
      final exp = p.spentVal(useSyp);
      if (inc > maxVal) maxVal = inc;
      if (exp > maxVal) maxVal = exp;
    }
    final effectiveMax = maxVal > 0 ? maxVal * 1.15 : 100.0;

    final usableWidth = math.max(1.0, size.width - (horizontalPad * 2));
    final stepX = points.length > 1 ? usableWidth / (points.length - 1) : 0.0;
    final baselineY = size.height * 0.92;
    final drawableHeight = size.height * 0.80;

    List<Offset> buildOffsets(double Function(_FlowPoint) selector) {
      return List<Offset>.generate(points.length, (i) {
        final rawX = points.length > 1
            ? horizontalPad + (i * stepX)
            : size.width / 2;
        final x = isRtl ? (size.width - rawX) : rawX;
        final ratio = (selector(points[i]) / effectiveMax).clamp(0.0, 1.0);
        final y = baselineY - (ratio * drawableHeight);
        return Offset(x, y);
      });
    }

    final incomeOffsets = buildOffsets((p) => p.incomeVal(useSyp));
    final expenseOffsets = buildOffsets((p) => p.spentVal(useSyp));

    // 3. Draw smooth cubic Bézier area + stroke (Expense behind, Income in front)
    _drawSeries(
      canvas: canvas,
      size: size,
      offsets: expenseOffsets,
      baselineY: baselineY,
      color: expenseColor,
      fillAlpha: 0.12,
    );
    _drawSeries(
      canvas: canvas,
      size: size,
      offsets: incomeOffsets,
      baselineY: baselineY,
      color: incomeColor,
      fillAlpha: 0.14,
    );

    // 4. Vertical dashed hairline indicator at the active selected index
    final safeIdx = selectedIndex.clamp(0, points.length - 1);
    final selInc = incomeOffsets[safeIdx];
    final selExp = expenseOffsets[safeIdx];
    final topY = math.min(selInc.dy, selExp.dy);

    final dashPaint = Paint()
      ..color = indicatorColor.withValues(alpha: 0.30)
      ..strokeWidth = 1.1;
    var curY = topY;
    while (curY < baselineY) {
      canvas.drawLine(
        Offset(selInc.dx, curY),
        Offset(selInc.dx, math.min(curY + 3.5, baselineY)),
        dashPaint,
      );
      curY += 6.5;
    }

    // 5. Draw subtle anchor points + glowing halo dots on the active point
    _drawAnchorDots(
      canvas: canvas,
      offsets: expenseOffsets,
      values: points.map((p) => p.spentVal(useSyp)).toList(),
      color: expenseColor,
      safeSelectedIdx: safeIdx,
    );
    _drawAnchorDots(
      canvas: canvas,
      offsets: incomeOffsets,
      values: points.map((p) => p.incomeVal(useSyp)).toList(),
      color: incomeColor,
      safeSelectedIdx: safeIdx,
    );
  }

  void _drawSeries({
    required Canvas canvas,
    required Size size,
    required List<Offset> offsets,
    required double baselineY,
    required Color color,
    required double fillAlpha,
  }) {
    if (offsets.isEmpty) return;

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 0; i < offsets.length - 1; i++) {
      final p0 = offsets[i];
      final p1 = offsets[i + 1];
      final midX = p0.dx + (p1.dx - p0.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Translucent gradient area fill
    final fillPath = Path.from(path)
      ..lineTo(offsets.last.dx, baselineY)
      ..lineTo(offsets.first.dx, baselineY)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: fillAlpha),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, baselineY))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    // Crisp smooth stroke
    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, strokePaint);
  }

  void _drawAnchorDots({
    required Canvas canvas,
    required List<Offset> offsets,
    required List<double> values,
    required Color color,
    required int safeSelectedIdx,
  }) {
    final dotPaint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < offsets.length; i++) {
      final isSelected = i == safeSelectedIdx;
      final val = values[i];

      if (isSelected) {
        // Outer glowing halo + crisp center dot (matches SmRevenueTrendChart)
        dotPaint.color = color.withValues(alpha: 0.20);
        canvas.drawCircle(offsets[i], 7.5, dotPaint);

        dotPaint.color = color;
        canvas.drawCircle(offsets[i], 3.8, dotPaint);
      } else if (!isDaily || val > 0) {
        dotPaint.color = color.withValues(alpha: 0.42);
        canvas.drawCircle(offsets[i], 2.4, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CashFlowBezierPainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.points != points ||
        oldDelegate.useSyp != useSyp ||
        oldDelegate.isDaily != isDaily ||
        oldDelegate.isRtl != isRtl ||
        oldDelegate.incomeColor != incomeColor ||
        oldDelegate.expenseColor != expenseColor ||
        oldDelegate.gridColor != gridColor;
  }
}

class _CompactLegendDot extends StatelessWidget {
  const _CompactLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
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
