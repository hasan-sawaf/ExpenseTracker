import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Clean, effortless daily Filters Bottom Sheet:
/// - Period (All / Today / Week / Month + optional Custom dates toggle)
/// - Currency (All / USD / SYP)
/// - Sort (Newest / Oldest / Highest / Lowest)
/// - Category chips
class TransactionFiltersSheet extends StatefulWidget {
  const TransactionFiltersSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const TransactionFiltersSheet(),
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

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: GlassCard(
              enableBlur: true,
              blurSigma: 14,
              borderRadius: GlassThemeTokens.modalRadius,
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
              child: Obx(() {
                final filter = txCtrl.filter.value;

                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: tokens.hintColor.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.filtersBtn,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              setState(() => _showCustomDates = false);
                              txCtrl.resetFilters();
                            },
                            icon: const Icon(LucideIcons.rotateCcw, size: 14),
                            label: Text(l10n.resetFilters),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 1. Period (Clean 4-pill quick row + optional Custom dates)
                      Row(
                        children: [
                          _SheetSectionLabel(l10n.filtersPeriodLabel),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => setState(
                              () => _showCustomDates = !_showCustomDates,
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
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.primary,
                                  ),
                                ),
                              ],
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

                      // 2. Currency (Clean 3-segment pill)
                      _SheetSectionLabel(l10n.currencyLabel),
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: tokens.inputFill,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: tokens.glassBorderSubtle),
                        ),
                        child: Row(
                          children: [
                            (null, l10n.filterQuickAll),
                            (CurrencyCode.usd, 'USD'),
                            (CurrencyCode.syp, 'SYP'),
                          ].map((opt) {
                            final selected = opt.$1 == filter.currency;
                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => txCtrl.setCurrencyFilter(opt.$1),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? tokens.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    opt.$2,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.white
                                          : tokens.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 3. Sort Order (4 crisp short chips)
                      _SheetSectionLabel(l10n.sortLabel),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          GlassPillButton(
                            label: l10n.sortNewestShort,
                            selected: filter.sort == TransactionSort.dateDesc,
                            onTap: () =>
                                txCtrl.setSort(TransactionSort.dateDesc),
                          ),
                          GlassPillButton(
                            label: l10n.sortOldestShort,
                            selected: filter.sort == TransactionSort.dateAsc,
                            onTap: () =>
                                txCtrl.setSort(TransactionSort.dateAsc),
                          ),
                          GlassPillButton(
                            label: l10n.sortHighestShort,
                            selected: filter.sort == TransactionSort.amountDesc,
                            onTap: () =>
                                txCtrl.setSort(TransactionSort.amountDesc),
                          ),
                          GlassPillButton(
                            label: l10n.sortLowestShort,
                            selected: filter.sort == TransactionSort.amountAsc,
                            onTap: () =>
                                txCtrl.setSort(TransactionSort.amountAsc),
                          ),
                        ],
                      ),
                      // 4. Income Sources Filter (only when not filtered exclusively to Expenses)
                      if (filter.type != TransactionType.expense) ...[
                        const SizedBox(height: 18),
                        _SheetSectionLabel(l10n.incomeSourcesTitle),
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            GlassPillButton(
                              label: l10n.filterQuickAll,
                              compact: true,
                              selected: filter.categories.isEmpty,
                              onTap: txCtrl.clearCategoriesFilter,
                            ),
                            ...TransactionCategory.incomeCategories.map(
                              (cat) => GlassPillButton(
                                label: CategoryStyles.localizedLabel(cat, l10n),
                                icon: CategoryStyles.of(cat).icon,
                                compact: true,
                                selected: filter.categories.contains(cat),
                                onTap: () => txCtrl.toggleCategoryFilter(cat),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 22),

                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: Text(
                            l10n.applyFiltersBtn,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ),
      ),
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
