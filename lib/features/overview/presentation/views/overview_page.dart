import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_shimmer.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/core/widgets/navigation/tab_scroll_coordinator.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/overview/presentation/controllers/overview_controller.dart';
import 'package:expense_tracker/features/overview/presentation/widgets/cash_flow_chart_card.dart';
import 'package:expense_tracker/features/overview/presentation/widgets/category_flow_card.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/settings/presentation/widgets/exchange_rate_sheet.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/cash_wallet_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/monthly_summary_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 1: Daily-use Monthly Overview with centered Month Switcher,
/// Unified Dual-Currency Net Balance Card (live USD | SYP conversion toggle +
/// Current USD & Current SYP balances + Income/Spent split), Quick-Action Row,
/// and Interactive Cash Flow & Breakdown Charts.
class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage>
    with BranchScrollMixin<OverviewPage> {
  @override
  int get branchIndex => 0;

  Future<void> _openMonthPickerSheet(
    BuildContext context, {
    required int year,
    required int month,
    required String languageCode,
    required void Function(int y, int m) onSelected,
  }) async {
    final l10n = AppLocalizations.of(context);
    var pickerYear = year;

    final now = DateTime.now().toUtc();

    await NativeBackdropFreeze.runWithFrozenBackdrop<void>(
      context,
      () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final tokens = ctx.glass;
            final isRtl = Directionality.of(ctx) == TextDirection.rtl;
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            final isArabic = languageCode == 'ar';
            final isViewingCurrentMonth =
                pickerYear == now.year && month == now.month && year == now.year;

            // Clean Apple grouped surface colors matching GlassSheetSurface
            final groupedTileBg =
                isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F5F9);
            final yearBarBg =
                isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F5F9);
            final activeSubtitle =
                '${AppFormatters.monthName(month, languageCode: languageCode)} $year';

            return GlassSheetSurface(
              maxWidth: 440,
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  // Header Row
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: tokens.primarySoft,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          LucideIcons.calendar,
                          size: 18,
                          color: tokens.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.selectMonthTitle,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              activeSubtitle,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppGlassIconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: LucideIcons.x,
                        sfSymbol: 'xmark',
                        tint: tokens.textMuted,
                        size: 36,
                        iconSize: 15,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Sleek Apple Rounded Year Stepper Bar
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: yearBarBg,
                      borderRadius: BorderRadius.circular(
                        GlassThemeTokens.pillRadius,
                      ),
                    ),
                    child: Row(
                      children: [
                        AppGlassIconButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setModalState(() => pickerYear--);
                          },
                          icon: isRtl
                              ? LucideIcons.chevronRight
                              : LucideIcons.chevronLeft,
                          sfSymbol: isRtl ? 'chevron.right' : 'chevron.left',
                          size: 38,
                          iconSize: 16,
                        ),
                        Expanded(
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                opacity: anim,
                                child: ScaleTransition(
                                  scale: Tween<double>(begin: 0.94, end: 1.0)
                                      .animate(anim),
                                  child: child,
                                ),
                              ),
                              child: LtrNumberText(
                                '$pickerYear',
                                key: ValueKey<int>(pickerYear),
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        AppGlassIconButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setModalState(() => pickerYear++);
                          },
                          icon: isRtl
                              ? LucideIcons.chevronLeft
                              : LucideIcons.chevronRight,
                          sfSymbol: isRtl ? 'chevron.left' : 'chevron.right',
                          size: 38,
                          iconSize: 16,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Spacious 3x4 Apple-Style Month Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.56,
                    ),
                    itemBuilder: (_, idx) {
                      final m = idx + 1;
                      final isSelected = m == month && pickerYear == year;
                      final isTodayMonth =
                          m == now.month && pickerYear == now.year;
                      final monthNum = m.toString().padLeft(2, '0');
                      final monthLabel = isArabic
                          ? AppFormatters.monthName(m, languageCode: 'ar')
                          : AppFormatters.monthShortName(
                              m,
                              languageCode: languageCode,
                            );

                      return Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelected(pickerYear, m);
                            Navigator.of(ctx).pop();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color.lerp(
                                          tokens.primary,
                                          Colors.white,
                                          0.14,
                                        )!,
                                        tokens.primary,
                                      ],
                                    )
                                  : null,
                              color: isSelected
                                  ? null
                                  : isTodayMonth
                                      ? tokens.primary.withValues(
                                          alpha: isDark ? 0.18 : 0.10,
                                        )
                                      : groupedTileBg,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: tokens.primary
                                            .withValues(alpha: 0.30),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                LtrNumberText(
                                  monthNum,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.78)
                                        : isTodayMonth
                                            ? tokens.primary
                                                .withValues(alpha: 0.85)
                                            : tokens.hintColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Flexible(
                                  child: Text(
                                    monthLabel,
                                    textAlign: TextAlign.center,
                                    maxLines: isArabic ? 2 : 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: isArabic ? 12.0 : 14.5,
                                      height: 1.15,
                                      fontWeight: isSelected || isTodayMonth
                                          ? FontWeight.w800
                                          : FontWeight.w700,
                                      color: isSelected
                                          ? Colors.white
                                          : isTodayMonth
                                              ? tokens.primary
                                              : tokens.textPrimary,
                                    ),
                                  ),
                                ),
                                if (isTodayMonth) ...[
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isSelected
                                          ? Colors.white
                                          : tokens.primary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  if (!isViewingCurrentMonth) ...[
                    const SizedBox(height: 16),
                    AppGlassButton(
                      label: l10n.currentMonthBtn,
                      icon: LucideIcons.calendarCheck,
                      variant: AppGlassButtonVariant.tinted,
                      tint: tokens.primary,
                      height: 48,
                      fontSize: 14.5,
                      onPressed: () {
                        onSelected(now.year, now.month);
                        Navigator.of(ctx).pop();
                      },
                    ),
                  ],
                ],
                ),
              ),
            );
          },
        );
      },
      ),
    );
  }

  Future<void> _openYearPickerSheet(
    BuildContext context, {
    required int year,
    required ValueChanged<int> onSelected,
  }) async {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now().toUtc();
    // Align 12-year page around the selected year (e.g., 2020..2031)
    var pageStartYear = year - ((year - 2020) % 12);
    if (year < 2020) {
      pageStartYear = ((year ~/ 12) * 12);
    }

    await NativeBackdropFreeze.runWithFrozenBackdrop<void>(
      context,
      () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        builder: (sheetCtx) {
          return StatefulBuilder(
            builder: (ctx, setModalState) {
              final tokens = ctx.glass;
              final isRtl = Directionality.of(ctx) == TextDirection.rtl;
              final isDark = Theme.of(ctx).brightness == Brightness.dark;
              final isViewingCurrentYear = year == now.year;

              final groupedTileBg =
                  isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F5F9);
              final rangeLabel = '$pageStartYear – ${pageStartYear + 11}';

              return GlassSheetSurface(
                maxWidth: 460,
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Row
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: tokens.primarySoft,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              LucideIcons.calendarRange,
                              size: 18,
                              color: tokens.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.selectYearTitle,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                LtrNumberText(
                                  '$year',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AppGlassIconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: LucideIcons.x,
                            sfSymbol: 'xmark',
                            tint: tokens.textMuted,
                            size: 36,
                            iconSize: 15,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Decade Range Stepper Bar
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: groupedTileBg,
                          borderRadius: BorderRadius.circular(
                            GlassThemeTokens.pillRadius,
                          ),
                        ),
                        child: Row(
                          children: [
                            AppGlassIconButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setModalState(() {
                                  if (pageStartYear > 1976) {
                                    pageStartYear -= 12;
                                  }
                                });
                              },
                              icon: isRtl
                                  ? LucideIcons.chevronRight
                                  : LucideIcons.chevronLeft,
                              sfSymbol:
                                  isRtl ? 'chevron.right' : 'chevron.left',
                              size: 38,
                              iconSize: 16,
                            ),
                            Expanded(
                              child: Center(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: LtrNumberText(
                                    rangeLabel,
                                    key: ValueKey<int>(pageStartYear),
                                    style: TextStyle(
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            AppGlassIconButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setModalState(() => pageStartYear += 12);
                              },
                              icon: isRtl
                                  ? LucideIcons.chevronLeft
                                  : LucideIcons.chevronRight,
                              sfSymbol:
                                  isRtl ? 'chevron.left' : 'chevron.right',
                              size: 38,
                              iconSize: 16,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Spacious 3x4 Year Grid
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 12,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.72,
                        ),
                        itemBuilder: (_, idx) {
                          final y = pageStartYear + idx;
                          final isSelected = y == year;
                          final isCurrentYear = y == now.year;

                          return Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                onSelected(y);
                                Navigator.of(ctx).pop();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                curve: Curves.easeOutCubic,
                                decoration: BoxDecoration(
                                  gradient: isSelected
                                      ? LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color.lerp(
                                              tokens.primary,
                                              Colors.white,
                                              0.14,
                                            )!,
                                            tokens.primary,
                                          ],
                                        )
                                      : null,
                                  color: isSelected
                                      ? null
                                      : isCurrentYear
                                          ? tokens.primary.withValues(
                                              alpha: isDark ? 0.18 : 0.10,
                                            )
                                          : groupedTileBg,
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: tokens.primary
                                                .withValues(alpha: 0.30),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    LtrNumberText(
                                      '$y',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: isSelected || isCurrentYear
                                            ? FontWeight.w800
                                            : FontWeight.w700,
                                        color: isSelected
                                            ? Colors.white
                                            : isCurrentYear
                                                ? tokens.primary
                                                : tokens.textPrimary,
                                      ),
                                    ),
                                    if (isCurrentYear) ...[
                                      const SizedBox(height: 4),
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isSelected
                                              ? Colors.white
                                              : tokens.primary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      if (!isViewingCurrentYear) ...[
                        const SizedBox(height: 16),
                        AppGlassButton(
                          label: l10n.currentYearBtn,
                          icon: LucideIcons.calendarCheck,
                          variant: AppGlassButtonVariant.tinted,
                          tint: tokens.primary,
                          height: 48,
                          fontSize: 14.5,
                          onPressed: () {
                            onSelected(now.year);
                            Navigator.of(ctx).pop();
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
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
      final balanceCurrency = settings.balanceCurrency;
      final dailyRate = settings.dailyRate;
      final summary = overviewCtrl.summary.value;
      final scope = overviewCtrl.scope.value;
      final year = overviewCtrl.year.value;
      final month = overviewCtrl.month.value;
      final flowMode = overviewCtrl.flowMode.value;
      final breakdownType = overviewCtrl.breakdownType.value;
      final isInitialLoading = overviewCtrl.isLoading.value ||
          (Get.isRegistered<OfflineSyncEngine>() &&
              Get.find<OfflineSyncEngine>().isInitialCloudLoading.value);

      final now = DateTime.now().toUtc();
      final isCurrentMonth = year == now.year && month == now.month;
      final isCurrentYear = year == now.year;

      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final chartsSideBySide = width >= AppConstants.tabletGridBreakpoint;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                children: [
                  // Fixed Header: Period Scope Switch + Contextual Month/Year Bar
                  Padding(
                    key: const ValueKey('overview_fixed_header'),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlassSegmentedControl<BalancePeriodScope>(
                          selected: scope,
                          onChanged: overviewCtrl.setScope,
                          expand: true,
                          selectedColor: context.glass.primary,
                          segments: [
                            GlassSegment(
                              value: BalancePeriodScope.month,
                              label: l10n.scopeMonth,
                            ),
                            GlassSegment(
                              value: BalancePeriodScope.year,
                              label: l10n.scopeYear,
                            ),
                            GlassSegment(
                              value: BalancePeriodScope.allTime,
                              label: l10n.scopeAllTime,
                            ),
                          ],
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: scope == BalancePeriodScope.allTime
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: scope == BalancePeriodScope.month
                                      ? _PeriodNavigatorBar(
                                          label:
                                              '${AppFormatters.monthName(month, languageCode: lang)} $year',
                                          isCurrentPeriod: isCurrentMonth,
                                          jumpCurrentLabel:
                                              l10n.currentMonthBtn,
                                          prevTooltip: l10n.prevMonth,
                                          nextTooltip: l10n.nextMonth,
                                          onPrev: overviewCtrl.previousMonth,
                                          onNext: overviewCtrl.nextMonth,
                                          onJumpCurrent:
                                              overviewCtrl.jumpToCurrentMonth,
                                          onTapLabel: () =>
                                              _openMonthPickerSheet(
                                            context,
                                            year: year,
                                            month: month,
                                            languageCode: lang,
                                            onSelected:
                                                overviewCtrl.selectMonth,
                                          ),
                                        )
                                      : _PeriodNavigatorBar(
                                          label: '$year',
                                          isCurrentPeriod: isCurrentYear,
                                          jumpCurrentLabel: l10n.currentYearBtn,
                                          prevTooltip: l10n.prevYear,
                                          nextTooltip: l10n.nextYear,
                                          onPrev: overviewCtrl.previousYear,
                                          onNext: overviewCtrl.nextYear,
                                          onJumpCurrent:
                                              overviewCtrl.jumpToCurrentYear,
                                          onTapLabel: () => _openYearPickerSheet(
                                            context,
                                            year: year,
                                            onSelected: overviewCtrl.selectYear,
                                          ),
                                        ),
                                ),
                        ),
                      ],
                    ),
                  ),

                  // Scrollable Body: Net Balance Card + Quick Actions + Charts
                  Expanded(
                    child: ListView(
                      key: const ValueKey('overview_scrollable_body'),
                      controller: branchScrollController,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
                      children: [
                        // 3. Unified Dual-Currency Net Balance Card (or Shimmer while loading)
                  if (isInitialLoading)
                    const _OverviewHeroShimmerCard()
                  else
                    _HeroNetBalanceCard(
                      summary: summary,
                      scope: scope,
                      balanceCurrency: balanceCurrency,
                      dailyRate: dailyRate,
                      languageCode: lang,
                      l10n: l10n,
                      onCurrencyChanged: settingsCtrl.setBalanceCurrency,
                      onRateTap: () => ExchangeRateSheet.show(context),
                    ),
                  const SizedBox(height: 14),

                  // 4. Spacious 2-Button Quick-Action Row
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionButton(
                          label: l10n.quickAddExpense,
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

                  // 5. Interactive Flow & Breakdown Charts (or Shimmer while loading)
                  if (isInitialLoading)
                    if (chartsSideBySide)
                      const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 135,
                            child: _OverviewChartShimmerCard(),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            flex: 100,
                            child: _OverviewChartShimmerCard(),
                          ),
                        ],
                      )
                    else ...[
                      const _OverviewChartShimmerCard(),
                      const SizedBox(height: 16),
                      const _OverviewChartShimmerCard(),
                    ]
                  else if (chartsSideBySide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 135,
                          child: CashFlowChartCard(
                            summary: summary,
                            flowMode: flowMode,
                            balanceCurrency: balanceCurrency,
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
                            balanceCurrency: balanceCurrency,
                            languageCode: lang,
                            onBreakdownTypeChanged:
                                overviewCtrl.setBreakdownType,
                            onItemTap: (item) {
                              if (breakdownType == TransactionType.income &&
                                  item.category != null) {
                                txCtrl.drillDownCategory(
                                  category: item.category!,
                                  type: TransactionType.income,
                                  year: year,
                                  month: month,
                                  scope: scope,
                                );
                              } else {
                                txCtrl.drillDownExpenseTitle(
                                  title: item.label,
                                  year: year,
                                  month: month,
                                  scope: scope,
                                );
                              }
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
                      balanceCurrency: balanceCurrency,
                      languageCode: lang,
                      onFlowModeChanged: overviewCtrl.setFlowMode,
                    ),
                    const SizedBox(height: 16),
                    CategoryFlowCard(
                      summary: summary,
                      breakdownType: breakdownType,
                      balanceCurrency: balanceCurrency,
                      languageCode: lang,
                      onBreakdownTypeChanged: overviewCtrl.setBreakdownType,
                      onItemTap: (item) {
                        if (breakdownType == TransactionType.income &&
                            item.category != null) {
                          txCtrl.drillDownCategory(
                            category: item.category!,
                            type: TransactionType.income,
                            year: year,
                            month: month,
                            scope: scope,
                          );
                        } else {
                          txCtrl.drillDownExpenseTitle(
                            title: item.label,
                            year: year,
                            month: month,
                            scope: scope,
                          );
                        }
                        context.go(AppRoutes.transactions);
                      },
                    ),
                  ],
                ],
                    ),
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

class _PeriodNavigatorBar extends StatelessWidget {
  const _PeriodNavigatorBar({
    required this.label,
    required this.isCurrentPeriod,
    required this.jumpCurrentLabel,
    required this.prevTooltip,
    required this.nextTooltip,
    required this.onPrev,
    required this.onNext,
    required this.onJumpCurrent,
    required this.onTapLabel,
  });

  final String label;
  final bool isCurrentPeriod;
  final String jumpCurrentLabel;
  final String prevTooltip;
  final String nextTooltip;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onJumpCurrent;
  final VoidCallback onTapLabel;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Row(
      children: [
        _CircleStepBtn(
          icon: isRtl ? LucideIcons.chevronRight : LucideIcons.chevronLeft,
          sfSymbol: isRtl ? 'chevron.right' : 'chevron.left',
          tooltip: prevTooltip,
          onTap: onPrev,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: AppGlassButton(
              label: label,
              icon: LucideIcons.calendar,
              sfSymbol: 'calendar',
              onPressed: onTapLabel,
              variant: AppGlassButtonVariant.glass,
              height: 38,
              expand: false,
              fontSize: 13.5,
              borderRadius: GlassThemeTokens.pillRadius,
              horizontalPadding: 14,
            ),
          ),
        ),
        if (!isCurrentPeriod) ...[
          const SizedBox(width: 6),
          AppGlassButton(
            label: jumpCurrentLabel,
            onPressed: onJumpCurrent,
            variant: AppGlassButtonVariant.tinted,
            height: 36,
            expand: false,
            fontSize: 11.5,
            borderRadius: GlassThemeTokens.pillRadius,
            horizontalPadding: 11,
          ),
        ],
        const SizedBox(width: 8),
        _CircleStepBtn(
          icon: isRtl ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
          sfSymbol: isRtl ? 'chevron.left' : 'chevron.right',
          tooltip: nextTooltip,
          onTap: onNext,
        ),
      ],
    );
  }
}

class _CircleStepBtn extends StatelessWidget {
  const _CircleStepBtn({
    required this.icon,
    required this.sfSymbol,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String sfSymbol;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppGlassIconButton(
      icon: icon,
      sfSymbol: sfSymbol,
      tooltip: tooltip,
      onPressed: onTap,
      size: 38,
      iconSize: 16,
    );
  }
}

/// Unified Hero Net Balance Card showing:
/// 1. Live combined Net Balance in USD or SYP (toggled with the clean USD | SYP pill)
///    - SYP: netSYP + (netUSD * dailyRate)
///    - USD: netUSD + (netSYP / dailyRate)
/// 2. Current USD and Current SYP cash-in-hand balances side-by-side (**All Time**
///    only; omitted for specific Month/Year filters where only that period's Net
///    Balance and Income/Spent flow apply)
/// 3. Period Income vs. Spent split and spent-ratio bar
class _HeroNetBalanceCard extends StatelessWidget {
  const _HeroNetBalanceCard({
    required this.summary,
    required this.scope,
    required this.balanceCurrency,
    required this.dailyRate,
    required this.languageCode,
    required this.l10n,
    required this.onCurrencyChanged,
    required this.onRateTap,
  });

  final MonthlySummaryEntity? summary;
  final BalancePeriodScope scope;
  final CurrencyCode balanceCurrency;
  final double dailyRate;
  final String languageCode;
  final AppLocalizations l10n;
  final ValueChanged<CurrencyCode> onCurrencyChanged;
  final VoidCallback onRateTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final wallet = summary?.wallet ?? CashWalletEntity.empty;
    final incomeUsd = summary?.totalIncomeUSD ?? 0;
    final incomeSyp = summary?.totalIncomeSYP ?? 0;
    final spentUsd = summary?.totalSpentUSD ?? 0;
    final spentSyp = summary?.totalSpentSYP ?? 0;
    final spentPct = summary?.spentPercentage;
    final count = summary?.totalTransactions ?? 0;

    final isSypMode = balanceCurrency == CurrencyCode.syp;
    final combinedUsd = wallet.combinedBalanceInUsd(dailyRate);
    final combinedSyp = wallet.combinedBalanceInSyp(dailyRate);

    final combinedNumeric = isSypMode ? combinedSyp.toDouble() : combinedUsd;
    final combinedSign = combinedNumeric > 0
        ? '+'
        : combinedNumeric < 0
            ? '−'
            : '';
    final heroAmountText = isSypMode
        ? '$combinedSign${AppFormatters.formatSyp(combinedSyp.abs(), languageCode: languageCode)}'
        : '$combinedSign${AppFormatters.formatUsd(combinedUsd.abs())}';

    final currentUsdText =
        '${wallet.walletUSD < 0 ? '−' : ''}${AppFormatters.formatUsd(wallet.walletUSD.abs())}';
    final currentSypText =
        '${wallet.walletSYP < 0 ? '−' : ''}${AppFormatters.formatSyp(wallet.walletSYP.abs(), languageCode: languageCode)}';
    final safeRate =
        dailyRate > 0 ? dailyRate : AppConstants.defaultExchangeRate;
    final currentUsdEqText = wallet.walletUSD != 0
        ? '≈ ${wallet.walletUSD < 0 ? '−' : ''}${AppFormatters.formatSyp((wallet.walletUSD.abs() * safeRate).round(), languageCode: languageCode)}'
        : null;
    final currentSypEqText = wallet.walletSYP != 0
        ? '≈ ${wallet.walletSYP < 0 ? '−' : ''}${AppFormatters.formatUsd(wallet.walletSYP.abs() / safeRate)}'
        : null;

    final incomeDisplay = AppFormatters.formatAmountForCurrency(
      usd: incomeUsd,
      syp: incomeSyp,
      currency: balanceCurrency,
      languageCode: languageCode,
    );
    final spentDisplay = AppFormatters.formatAmountForCurrency(
      usd: spentUsd,
      syp: spentSyp,
      currency: balanceCurrency,
      languageCode: languageCode,
    );

    return GlassCard(
      padding: const EdgeInsets.all(20),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Row: Net Balance label + Entries pill + USD | SYP Currency Toggle
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.netBalance,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: tokens.textMuted,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.primarySoft,
                        borderRadius:
                            BorderRadius.circular(GlassThemeTokens.pillRadius),
                      ),
                      child: Text(
                        l10n.entriesCountLabel(count),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: tokens.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Smooth Sliding Direction-Locked USD | SYP Switch
              GlassSegmentedControl<CurrencyCode>(
                selected: balanceCurrency,
                onChanged: onCurrencyChanged,
                compact: true,
                width: 116,
                selectedColor: tokens.primary,
                directionLocked: true,
                segments: const [
                  GlassSegment(value: CurrencyCode.usd, label: 'USD'),
                  GlassSegment(value: CurrencyCode.syp, label: 'SYP'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Hero Combined Balance Amount
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: LtrNumberText(
              heroAmountText,
              style: TextStyle(
                fontSize: 33,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
                color: combinedNumeric < 0 ? tokens.danger : tokens.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 5),

          // Tappable Conversion Rate Caption
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              onTap: onRateTap,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.arrowLeftRight,
                      size: 12,
                      color: tokens.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      l10n.convertedAtRateHint(
                        AppFormatters.formatRate(dailyRate),
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Current USD & Current SYP Side-by-Side Balances (All Time only;
          // month/year filters show that period's Net Balance and Income/Spent).
          if (scope == BalancePeriodScope.allTime) ...[
            Row(
              key: const ValueKey('overview_current_balances_row'),
              children: [
                Expanded(
                  child: _CurrencyBalanceTile(
                    badge: 'USD',
                    badgeColor: tokens.primary,
                    badgeBg: tokens.primarySoft,
                    label: l10n.currentUsdBalanceLabel,
                    amount: currentUsdText,
                    equivalent: currentUsdEqText,
                    isNegative: wallet.walletUSD < 0,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CurrencyBalanceTile(
                    badge: 'SYP',
                    badgeColor: tokens.income,
                    badgeBg: tokens.incomeBg,
                    label: l10n.currentSypBalanceLabel,
                    amount: currentSypText,
                    equivalent: currentSypEqText,
                    isNegative: wallet.walletSYP < 0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Compact Monthly Income vs. Spent Row
          Row(
            children: [
              Expanded(
                child: _MiniFlowTile(
                  label: l10n.totalIncome,
                  icon: LucideIcons.arrowUpRight,
                  accent: tokens.income,
                  bg: tokens.incomeBg,
                  border: tokens.incomeBorder,
                  value: incomeDisplay,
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
                  value: spentDisplay,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Spent Ratio Bar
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
                : (scope == BalancePeriodScope.month
                    ? l10n.noIncomeRecorded
                    : l10n.noIncomeRecordedPeriod),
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

class _CurrencyBalanceTile extends StatelessWidget {
  const _CurrencyBalanceTile({
    required this.badge,
    required this.badgeColor,
    required this.badgeBg,
    required this.label,
    required this.amount,
    required this.isNegative,
    this.equivalent,
  });

  final String badge;
  final Color badgeColor;
  final Color badgeBg;
  final String label;
  final String amount;
  final bool isNegative;
  final String? equivalent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: tokens.inputFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.glassBorderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    label,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: LtrNumberText(
              amount,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: isNegative ? tokens.danger : tokens.textPrimary,
              ),
            ),
          ),
          if (equivalent != null) ...[
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: LtrNumberText(
                equivalent!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.textMuted,
                ),
              ),
            ),
          ],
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
    required this.value,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final Color bg;
  final Color border;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13.5, color: accent),
              const SizedBox(width: 5),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    label,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: LtrNumberText(
              value,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.label,
    required this.color,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final Color color;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (PlatformLiquidGlass.isIos(context)) {
      return AppGlassButton(
        label: label,
        icon: LucideIcons.plus,
        onPressed: onTap,
        variant: AppGlassButtonVariant.glass,
        tint: color,
        height: 48,
        fontSize: 14,
      );
    }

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


class _OverviewHeroShimmerCard extends StatelessWidget {
  const _OverviewHeroShimmerCard();

  @override
  Widget build(BuildContext context) {
    return const GlassCard(
      padding: EdgeInsets.all(20),
      borderRadius: 24,
      child: GlassShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerBox(width: 136, height: 18, borderRadius: 8),
                ShimmerBox(width: 112, height: 34, borderRadius: 999),
              ],
            ),
            SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ShimmerBox(width: 210, height: 36, borderRadius: 10),
            ),
            SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ShimmerBox(width: 155, height: 14, borderRadius: 7),
            ),
            SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: ShimmerBox(height: 78, borderRadius: 16)),
                SizedBox(width: 10),
                Expanded(child: ShimmerBox(height: 78, borderRadius: 16)),
              ],
            ),
            SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: ShimmerBox(height: 58, borderRadius: 14)),
                SizedBox(width: 10),
                Expanded(child: ShimmerBox(height: 58, borderRadius: 14)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewChartShimmerCard extends StatelessWidget {
  const _OverviewChartShimmerCard();

  @override
  Widget build(BuildContext context) {
    return const GlassCard(
      padding: EdgeInsets.all(18),
      borderRadius: 22,
      child: GlassShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerBox(width: 110, height: 18, borderRadius: 8),
                ShimmerBox(width: 148, height: 32, borderRadius: 999),
              ],
            ),
            SizedBox(height: 16),
            ShimmerBox(height: 150, borderRadius: 16),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerBox(width: 72, height: 12, borderRadius: 6),
                ShimmerBox(width: 72, height: 12, borderRadius: 6),
                ShimmerBox(width: 72, height: 12, borderRadius: 6),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
