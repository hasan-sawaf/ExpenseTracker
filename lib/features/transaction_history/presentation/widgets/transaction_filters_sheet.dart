import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Clean, effortless 120 FPS Filters Bottom Sheet (live-applies every filter
/// immediately with zero redundant Apply button):
/// - Type (All / Expenses / Income)
/// - Period (All / Today / Week / Month + optional Custom dates)
/// - Currency (All / USD / SYP sliding Liquid Glass switch)
/// - Sort (Newest / Oldest / Highest / Lowest)
/// - Income Sources (category chips when not restricted exclusively to Expenses)
class TransactionFiltersSheet extends StatefulWidget {
  const TransactionFiltersSheet({super.key});

  static Future<void> show(BuildContext context) {
    return NativeBackdropFreeze.runWithFrozenBackdrop<void>(
      context,
      () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const TransactionFiltersSheet(),
      ),
    );
  }

  @override
  State<TransactionFiltersSheet> createState() =>
      _TransactionFiltersSheetState();
}

class _TransactionFiltersSheetState extends State<TransactionFiltersSheet> {
  bool _showCustomDates = false;

  @override
  void initState() {
    super.initState();
    final f = Get.find<TransactionsController>().filter.value;
    _showCustomDates = f.preset == DatePreset.custom;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final txCtrl = Get.find<TransactionsController>();
    final lang = Get.find<AppSettingsController>().languageCode;
    final isIos = PlatformLiquidGlass.isIos(context);

    return GlassSheetSurface(
      maxWidth: 520,
      maxHeightFactor: 0.86,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      child: Obx(() {
        final filter = txCtrl.filter.value;

        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.filtersBtn,
                      style: TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  AppGlassButton(
                    label: l10n.resetFilters,
                    icon: LucideIcons.rotateCcw,
                    variant: isIos
                        ? AppGlassButtonVariant.tinted
                        : AppGlassButtonVariant.plain,
                    tint: tokens.primary,
                    height: 36,
                    expand: false,
                    fontSize: 13,
                    horizontalPadding: isIos ? 12 : 10,
                    onPressed: () {
                      setState(() => _showCustomDates = false);
                      txCtrl.resetFilters();
                    },
                  ),
                  const SizedBox(width: 6),
                  AppGlassIconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: LucideIcons.x,
                    sfSymbol: 'xmark',
                    tint: tokens.textMuted,
                    size: 36,
                    iconSize: 16,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 1. Type (All / Expenses / Income)
              _SheetSectionLabel(l10n.filterTypeLabel),
              const SizedBox(height: 9),
              GlassSegmentedControl<TransactionType?>(
                expand: true,
                compact: true,
                selected: filter.type,
                onChanged: txCtrl.setTypeFilter,
                segments: [
                  GlassSegment(
                    value: null,
                    label: l10n.filterAll,
                    activeColor: tokens.primary,
                  ),
                  GlassSegment(
                    value: TransactionType.expense,
                    label: l10n.filterExpenses,
                    activeColor: tokens.expense,
                  ),
                  GlassSegment(
                    value: TransactionType.income,
                    label: l10n.filterIncome,
                    activeColor: tokens.income,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 2. Period (4 quick pills + optional Custom dates)
              Row(
                children: [
                  _SheetSectionLabel(l10n.filtersPeriodLabel),
                  const Spacer(),
                  if (isIos)
                    GlassPillButton(
                      label: l10n.filtersCustomDates,
                      icon: LucideIcons.calendarRange,
                      sfSymbol: 'calendar',
                      compact: true,
                      selected: _showCustomDates,
                      tintColor: tokens.primary,
                      onTap: () => setState(
                        () => _showCustomDates = !_showCustomDates,
                      ),
                    )
                  else
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(
                        () => _showCustomDates = !_showCustomDates,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.calendarRange,
                              size: 13.5,
                              color: tokens.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              l10n.filtersCustomDates,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: tokens.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  GlassPillButton(
                    label: l10n.filterQuickAll,
                    selected: filter.preset == DatePreset.all,
                    onTap: () {
                      setState(() => _showCustomDates = false);
                      txCtrl.selectDatePreset(DatePreset.all);
                    },
                  ),
                  GlassPillButton(
                    label: l10n.presetToday,
                    selected: filter.preset == DatePreset.today,
                    onTap: () {
                      setState(() => _showCustomDates = false);
                      txCtrl.selectDatePreset(DatePreset.today);
                    },
                  ),
                  GlassPillButton(
                    label: l10n.filterQuickWeek,
                    selected: filter.preset == DatePreset.week,
                    onTap: () {
                      setState(() => _showCustomDates = false);
                      txCtrl.selectDatePreset(DatePreset.week);
                    },
                  ),
                  GlassPillButton(
                    label: l10n.filterQuickMonth,
                    selected: filter.preset == DatePreset.month,
                    onTap: () {
                      setState(() => _showCustomDates = false);
                      txCtrl.selectDatePreset(DatePreset.month);
                    },
                  ),
                ],
              ),

              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: _showCustomDates
                    ? Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: _DatePickTile(
                                label: l10n.fromDate,
                                value: filter.startDate != null
                                    ? AppFormatters.formatUtcDate(
                                        filter.startDate!,
                                        languageCode: lang,
                                      )
                                    : '—',
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: (filter.startDate ??
                                            DateTime.now())
                                        .toLocal(),
                                    firstDate: DateTime(1970),
                                    lastDate: DateTime(2100),
                                  );
                                  if (picked != null) {
                                    txCtrl.setStartDate(
                                      DateTime.utc(
                                        picked.year,
                                        picked.month,
                                        picked.day,
                                      ),
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _DatePickTile(
                                label: l10n.toDate,
                                value: filter.endDate != null
                                    ? AppFormatters.formatUtcDate(
                                        filter.endDate!,
                                        languageCode: lang,
                                      )
                                    : '—',
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: (filter.endDate ??
                                            DateTime.now())
                                        .toLocal(),
                                    firstDate: DateTime(1970),
                                    lastDate: DateTime(2100),
                                  );
                                  if (picked != null) {
                                    txCtrl.setEndDate(
                                      DateTime.utc(
                                        picked.year,
                                        picked.month,
                                        picked.day,
                                      ),
                                    );
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 18),

              // 3. Currency (Smooth Sliding Liquid Glass Switch)
              _SheetSectionLabel(l10n.currencyLabel),
              const SizedBox(height: 9),
              GlassSegmentedControl<CurrencyCode?>(
                expand: true,
                compact: true,
                selected: filter.currency,
                selectedColor: tokens.primary,
                onChanged: txCtrl.setCurrencyFilter,
                segments: [
                  GlassSegment(value: null, label: l10n.filterQuickAll),
                  const GlassSegment(value: CurrencyCode.usd, label: 'USD'),
                  const GlassSegment(value: CurrencyCode.syp, label: 'SYP'),
                ],
              ),
              const SizedBox(height: 18),

              // 4. Sort Order (4 crisp tactile pills)
              _SheetSectionLabel(l10n.sortLabel),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  GlassPillButton(
                    label: l10n.sortNewestShort,
                    selected: filter.sort == TransactionSort.dateDesc,
                    onTap: () => txCtrl.setSort(TransactionSort.dateDesc),
                  ),
                  GlassPillButton(
                    label: l10n.sortOldestShort,
                    selected: filter.sort == TransactionSort.dateAsc,
                    onTap: () => txCtrl.setSort(TransactionSort.dateAsc),
                  ),
                  GlassPillButton(
                    label: l10n.sortHighestShort,
                    selected: filter.sort == TransactionSort.amountDesc,
                    onTap: () => txCtrl.setSort(TransactionSort.amountDesc),
                  ),
                  GlassPillButton(
                    label: l10n.sortLowestShort,
                    selected: filter.sort == TransactionSort.amountAsc,
                    onTap: () => txCtrl.setSort(TransactionSort.amountAsc),
                  ),
                ],
              ),

              // 5. Income Sources Filter (always shown; disabled when Expenses-only is selected)
              const SizedBox(height: 18),
              Builder(
                builder: (context) {
                  final incomeDisabled =
                      filter.type == TransactionType.expense;
                  return Column(
                    key: const ValueKey('filters_income_sources_section'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: incomeDisabled ? 0.48 : 1.0,
                        child: _SheetSectionLabel(l10n.incomeSourcesTitle),
                      ),
                      const SizedBox(height: 9),
                      IgnorePointer(
                        ignoring: incomeDisabled,
                        child: Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            GlassPillButton(
                              key: const ValueKey('filter_income_cat_all'),
                              label: l10n.filterQuickAll,
                              compact: true,
                              enabled: !incomeDisabled,
                              selected:
                                  !incomeDisabled && filter.categories.isEmpty,
                              onTap: incomeDisabled
                                  ? null
                                  : txCtrl.clearCategoriesFilter,
                            ),
                            ...TransactionCategory.incomeCategories.map(
                              (cat) => GlassPillButton(
                                key: ValueKey(
                                  'filter_income_cat_${cat.name}',
                                ),
                                label: CategoryStyles.localizedLabel(cat, l10n),
                                icon: CategoryStyles.of(cat).icon,
                                compact: true,
                                enabled: !incomeDisabled,
                                selected: !incomeDisabled &&
                                    filter.categories.contains(cat),
                                onTap: incomeDisabled
                                    ? null
                                    : () => txCtrl.toggleCategoryFilter(cat),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 6),
            ],
          ),
        );
      }),
    );
  }
}

class _SheetSectionLabel extends StatelessWidget {
  const _SheetSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: context.glass.textMuted,
      ),
    );
  }
}

class _DatePickTile extends StatelessWidget {
  const _DatePickTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.inputFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.glassBorderSubtle),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.calendar, size: 15, color: tokens.hintColor),
          ],
        ),
      ),
    );
  }
}
