import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/app_illustration.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_shimmer.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/core/widgets/navigation/tab_scroll_coordinator.dart';
import 'package:expense_tracker/features/conversions/presentation/views/convert_income_sheet.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/widgets/transaction_detail_sheet.dart';
import 'package:expense_tracker/features/transaction_history/presentation/widgets/transaction_filters_sheet.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_filter.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 3: Clean daily-fintech Transactions History with animated search field,
/// Filters Bottom Sheet, compact 3-column summary card, date-grouped rows,
/// and tap-to-open Transaction Detail & Actions sheet.
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage>
    with BranchScrollMixin<TransactionsPage> {
  @override
  int get branchIndex => 3;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_DateGroup> _groupByDate(
    List<TransactionEntity> items,
    String lang,
    AppLocalizations l10n,
  ) {
    final nowUtc = DateTime.now().toUtc();
    final todayKey = _dayKey(nowUtc);
    final yesterdayKey = _dayKey(nowUtc.subtract(const Duration(days: 1)));

    final groups = <_DateGroup>[];
    final byKey = <String, _DateGroup>{};

    for (final item in items) {
      final key = _dayKey(item.date);
      final existing = byKey[key];
      if (existing != null) {
        existing.items.add(item);
      } else {
        final label = key == todayKey
            ? l10n.dateGroupToday
            : key == yesterdayKey
                ? l10n.dateGroupYesterday
                : AppFormatters.formatUtcDate(item.date, languageCode: lang);
        final group = _DateGroup(key: key, label: label, items: [item]);
        byKey[key] = group;
        groups.add(group);
      }
    }
    return groups;
  }

  String _dayKey(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year}-${u.month}-${u.day}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final txCtrl = Get.find<TransactionsController>();
    final settingsCtrl = Get.find<AppSettingsController>();

    return Obx(() {
      final settings = settingsCtrl.settings.value;
      final lang = settings.locale.languageCode;
      final balanceCurrency = settings.balanceCurrency;
      final dailyRate = settings.dailyRate;
      final filter = txCtrl.filter.value;
      final items = txCtrl.filteredTransactions;
      final summary = txCtrl.filteredSummary.value;
      final activeCount = txCtrl.activeSecondaryFilterCount;
      final isSortedByDate = filter.sort == TransactionSort.dateDesc ||
          filter.sort == TransactionSort.dateAsc;
      final showShimmer = (txCtrl.isLoading.value ||
              (Get.isRegistered<OfflineSyncEngine>() &&
                  Get.find<OfflineSyncEngine>().isInitialCloudLoading.value)) &&
          items.isEmpty;

      // Keep search field synced when Reset Filters, session reset, or
      // Overview drill-down runs.
      if (txCtrl.searchText.value != _searchCtrl.text &&
          (txCtrl.searchText.value.isEmpty ||
              !FocusScope.of(context).hasFocus)) {
        _searchCtrl.text = txCtrl.searchText.value;
      }

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            children: [
              // Fixed Header: Search + Filters, Type Pills, and (Income | Spent | Net) Bar
              Padding(
                key: const ValueKey('transactions_fixed_header'),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1. Search Bar + Filters Bottom Sheet Trigger
                    Row(
                      children: [
                        Expanded(
                          child: GlassTextField(
                            controller: _searchCtrl,
                            hintText: l10n.searchSimplePlaceholder,
                            prefixIcon: LucideIcons.search,
                            showClearButton: true,
                            onChanged: txCtrl.setSearchQuery,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (PlatformLiquidGlass.isIos(context))
                          activeCount > 0
                              ? AppGlassButton(
                                  label: '$activeCount',
                                  icon: LucideIcons.slidersHorizontal,
                                  sfSymbol: 'slider.horizontal.3',
                                  variant: AppGlassButtonVariant.prominent,
                                  tint: tokens.primary,
                                  height: 48,
                                  expand: false,
                                  fontSize: 14,
                                  horizontalPadding: 14,
                                  borderRadius: GlassThemeTokens.pillRadius,
                                  onPressed: () =>
                                      TransactionFiltersSheet.show(context),
                                )
                              : AppGlassIconButton(
                                  onPressed: () =>
                                      TransactionFiltersSheet.show(context),
                                  icon: LucideIcons.slidersHorizontal,
                                  sfSymbol: 'slider.horizontal.3',
                                  tooltip: l10n.filtersBtn,
                                  size: 48,
                                  iconSize: 18,
                                )
                        else
                          InkWell(
                            onTap: () => TransactionFiltersSheet.show(context),
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              height: 50,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: activeCount > 0
                                    ? tokens.primary
                                    : tokens.inputFill,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: activeCount > 0
                                      ? tokens.primary
                                      : tokens.glassBorderSubtle,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.slidersHorizontal,
                                    size: 16,
                                    color: activeCount > 0
                                        ? Colors.white
                                        : tokens.textPrimary,
                                  ),
                                  if (activeCount > 0) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.white.withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: LtrNumberText(
                                        '$activeCount',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 2. Type Filter Pills + Entries Count
                    Row(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                GlassPillButton(
                                  label: l10n.filterAll,
                                  compact: true,
                                  selected: filter.type == null,
                                  onTap: () => txCtrl.setTypeFilter(null),
                                ),
                                const SizedBox(width: 7),
                                GlassPillButton(
                                  label: l10n.filterExpenses,
                                  compact: true,
                                  selected:
                                      filter.type == TransactionType.expense,
                                  onTap: () => txCtrl
                                      .setTypeFilter(TransactionType.expense),
                                ),
                                const SizedBox(width: 7),
                                GlassPillButton(
                                  label: l10n.filterIncome,
                                  compact: true,
                                  selected:
                                      filter.type == TransactionType.income,
                                  onTap: () => txCtrl
                                      .setTypeFilter(TransactionType.income),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.entriesCountLabel(items.length),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 3. Compact 3-Column Filtered Summary Card (or Shimmer)
                    if (showShimmer)
                      const _TransactionsSummaryShimmer()
                    else
                      _FilteredSummaryBar(
                        summary: summary,
                        balanceCurrency: balanceCurrency,
                        languageCode: lang,
                        l10n: l10n,
                      ),
                  ],
                ),
              ),

              // Scrollable Content: History Cards Only
              Expanded(
                child: ListView(
                  key: const ValueKey('transactions_scrollable_cards'),
                  controller: branchScrollController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
                  children: [
                    if (showShimmer)
                      const _TransactionsListShimmer()
                    else if (items.isEmpty)
                      GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 30,
                        ),
                        child: Column(
                          children: [
                            AppIllustration(
                              assetPath: AppAssets.emptyTransactions,
                              size: 132,
                              haloColor: tokens.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.emptyExpenses,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (isSortedByDate)
                      ..._groupByDate(items, lang, l10n).map(
                        (group) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 8,
                                  left: 4,
                                  right: 4,
                                ),
                                child: Text(
                                  group.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ),
                              GlassCard(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                borderRadius: 20,
                                child: Column(
                                  children: List.generate(group.items.length, (i) {
                                    final item = group.items[i];
                                    return Column(
                                      children: [
                                        _CleanTransactionRow(
                                          item: item,
                                          dailyRate: dailyRate,
                                          languageCode: lang,
                                          l10n: l10n,
                                          onTap: () =>
                                              TransactionDetailSheet.show(
                                            context,
                                            transaction: item,
                                          ),
                                          onConvertTap: item.isUsdIncome
                                              ? () => ConvertIncomeSheet.show(
                                                    context,
                                                    income: item,
                                                  )
                                              : null,
                                        ),
                                        if (i < group.items.length - 1)
                                          Divider(
                                            height: 1,
                                            indent: 66,
                                            endIndent: 16,
                                            color: tokens.glassBorderSubtle,
                                          ),
                                      ],
                                    );
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        borderRadius: 20,
                        child: Column(
                          children: List.generate(items.length, (i) {
                            final item = items[i];
                            return Column(
                              children: [
                                _CleanTransactionRow(
                                  item: item,
                                  dailyRate: dailyRate,
                                  languageCode: lang,
                                  l10n: l10n,
                                  showDateInSubtitle: true,
                                  onTap: () => TransactionDetailSheet.show(
                                    context,
                                    transaction: item,
                                  ),
                                  onConvertTap: item.isUsdIncome
                                      ? () => ConvertIncomeSheet.show(
                                            context,
                                            income: item,
                                          )
                                      : null,
                                ),
                                if (i < items.length - 1)
                                  Divider(
                                    height: 1,
                                    indent: 66,
                                    endIndent: 16,
                                    color: tokens.glassBorderSubtle,
                                  ),
                              ],
                            );
                          }),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _DateGroup {
  _DateGroup({
    required this.key,
    required this.label,
    required this.items,
  });

  final String key;
  final String label;
  final List<TransactionEntity> items;
}

class _FilteredSummaryBar extends StatelessWidget {
  const _FilteredSummaryBar({
    required this.summary,
    required this.balanceCurrency,
    required this.languageCode,
    required this.l10n,
  });

  final FilteredSummaryEntity summary;
  final CurrencyCode balanceCurrency;
  final String languageCode;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    String primaryVal(double usd, int syp) {
      return AppFormatters.formatAmountForCurrency(
        usd: usd,
        syp: syp,
        currency: balanceCurrency,
        languageCode: languageCode,
      );
    }

    final netSign = summary.netBalanceUSD > 0
        ? '+'
        : summary.netBalanceUSD < 0
            ? '−'
            : '';

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      borderRadius: 18,
      child: Row(
        children: [
          Expanded(
            child: _SummaryColumn(
              label: l10n.filteredIncome.replaceAll(':', ''),
              value: primaryVal(summary.totalIncomeUSD, summary.totalIncomeSYP),
              color: tokens.income,
            ),
          ),
          Container(width: 1, height: 28, color: tokens.glassBorderSubtle),
          Expanded(
            child: _SummaryColumn(
              label: l10n.filteredSpent.replaceAll(':', ''),
              value: primaryVal(summary.totalSpentUSD, summary.totalSpentSYP),
              color: tokens.expense,
            ),
          ),
          Container(width: 1, height: 28, color: tokens.glassBorderSubtle),
          Expanded(
            child: _SummaryColumn(
              label: l10n.filteredNet.replaceAll(':', ''),
              value:
                  '$netSign${primaryVal(summary.netBalanceUSD.abs(), summary.netBalanceSYP.abs())}',
              color: summary.netBalanceUSD >= 0 ? tokens.primary : tokens.danger,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  const _SummaryColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.glass.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        LtrNumberText(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Scannable, uncluttered daily transaction row.
/// Tapping anywhere opens [TransactionDetailSheet] with Edit / Convert / Delete & notes.
class _CleanTransactionRow extends StatelessWidget {
  const _CleanTransactionRow({
    required this.item,
    required this.dailyRate,
    required this.languageCode,
    required this.l10n,
    required this.onTap,
    this.onConvertTap,
    this.showDateInSubtitle = false,
  });

  final TransactionEntity item;
  final double dailyRate;
  final String languageCode;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final VoidCallback? onConvertTap;
  final bool showDateInSubtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final accent = item.isIncome ? tokens.income : tokens.expense;
    final sign = item.isIncome ? '+' : '−';

    final String mainAmt;
    final String subAmt;
    if (item.currency == CurrencyCode.syp) {
      mainAmt =
          '$sign${AppFormatters.formatSyp(item.amount, languageCode: languageCode)}';
      subAmt = '≈ ${AppFormatters.formatUsd(item.valueInUsd(dailyRate))}';
    } else {
      mainAmt = '$sign${AppFormatters.formatUsd(item.amount)}';
      subAmt =
          '≈ ${AppFormatters.formatSyp(item.valueInSyp(dailyRate), languageCode: languageCode)}';
    }

    final displayTitle = CategoryStyles.displayTitle(item, l10n);
    final subtitleParts = <String>[
      item.currency.value,
      if (showDateInSubtitle)
        AppFormatters.formatUtcDate(item.date, languageCode: languageCode),
      if (item.notes.trim().isNotEmpty) item.notes.trim(),
    ];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CategoryIconBadge(
              category: item.category,
              size: 42,
              iconSize: 19,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          subtitleParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textMuted,
                          ),
                        ),
                      ),
                      if (item.isUsdIncome &&
                          item.remainingUSD > 0 &&
                          onConvertTap != null) ...[
                        const SizedBox(width: 7),
                        GestureDetector(
                          onTap: onConvertTap,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.arrowLeftRight,
                                  size: 10.5,
                                  color: tokens.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${item.conversionPercentage}%',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                LtrNumberText(
                  mainAmt,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                if (subAmt.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  LtrNumberText(
                    subAmt,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}


class _TransactionsSummaryShimmer extends StatelessWidget {
  const _TransactionsSummaryShimmer();

  @override
  Widget build(BuildContext context) {
    return const GlassCard(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      borderRadius: 18,
      child: GlassShimmer(
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  ShimmerBox(width: 54, height: 11, borderRadius: 6),
                  SizedBox(height: 8),
                  ShimmerBox(width: 82, height: 18, borderRadius: 8),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  ShimmerBox(width: 54, height: 11, borderRadius: 6),
                  SizedBox(height: 8),
                  ShimmerBox(width: 82, height: 18, borderRadius: 8),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  ShimmerBox(width: 54, height: 11, borderRadius: 6),
                  SizedBox(height: 8),
                  ShimmerBox(width: 82, height: 18, borderRadius: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionsListShimmer extends StatelessWidget {
  const _TransactionsListShimmer();

  @override
  Widget build(BuildContext context) {
    return GlassShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 10, left: 4, right: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ShimmerBox(width: 96, height: 14, borderRadius: 7),
            ),
          ),
          ...List.generate(
            4,
            (_) => const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: GlassCard(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                borderRadius: 18,
                child: Row(
                  children: [
                    ShimmerBox(width: 42, height: 42, borderRadius: 12),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerBox(width: 140, height: 15, borderRadius: 7),
                          SizedBox(height: 7),
                          ShimmerBox(width: 88, height: 11, borderRadius: 6),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    ShimmerBox(width: 74, height: 20, borderRadius: 8),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
