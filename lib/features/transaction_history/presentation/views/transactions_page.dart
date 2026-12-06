import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/views/edit_transaction_sheet.dart';
import 'package:expense_tracker/features/conversions/presentation/views/convert_income_sheet.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_filter.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 3: Transactions History, Debounced Search, Collapsible Advanced Filters,
/// Filtered Summary Strip, and full interactive Transaction Cards.
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _searchCtrl = TextEditingController();
  final _minUsdCtrl = TextEditingController();
  final _maxUsdCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    _minUsdCtrl.dispose();
    _maxUsdCtrl.dispose();
    super.dispose();
  }

  Future<bool> _confirmDialog(BuildContext context, String message) async {
    final l10n = AppLocalizations.of(context);
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.glass.danger,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.deleteBtn),
          ),
        ],
      ),
    );
    return res ?? false;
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
      final displayCurrency = settings.displayCurrency;
      final filter = txCtrl.filter.value;
      final items = txCtrl.filteredTransactions;
      final summary = txCtrl.filteredSummary.value;
      final expanded = txCtrl.filtersExpanded.value;
      final activeCount = filter.activeAdvancedFilterCount;

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 104),
            children: [
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header + Count Badge + Type Pills
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.historyHeading,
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
                                '${items.length}',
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
                          spacing: 6,
                          children: [
                            GlassPillButton(
                              label: l10n.filterAll,
                              selected: filter.type == null,
                              onTap: () => txCtrl.setTypeFilter(null),
                            ),
                            GlassPillButton(
                              label: l10n.filterExpenses,
                              selected: filter.type == TransactionType.expense,
                              onTap: () => txCtrl
                                  .setTypeFilter(TransactionType.expense),
                            ),
                            GlassPillButton(
                              label: l10n.filterIncome,
                              selected: filter.type == TransactionType.income,
                              onTap: () =>
                                  txCtrl.setTypeFilter(TransactionType.income),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Search Bar + Collapsible Filters Button
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: txCtrl.setSearchQuery,
                            decoration: InputDecoration(
                              hintText: l10n.searchPlaceholder,
                              prefixIcon: const Icon(
                                LucideIcons.search,
                                size: 17,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide(
                                  color: tokens.glassBorder,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide(
                                  color: tokens.glassBorder,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GlassPillButton(
                          label: activeCount > 0
                              ? '${l10n.filtersBtn} ($activeCount)'
                              : l10n.filtersBtn,
                          icon: LucideIcons.funnel,
                          selected: expanded || activeCount > 0,
                          onTap: txCtrl.toggleFiltersPanel,
                        ),
                      ],
                    ),

                    // Collapsible Filters Panel
                    if (expanded) ...[
                      const SizedBox(height: 12),
                      _FiltersPanel(
                        filter: filter,
                        languageCode: lang,
                        l10n: l10n,
                        minUsdCtrl: _minUsdCtrl,
                        maxUsdCtrl: _maxUsdCtrl,
                        txCtrl: txCtrl,
                        onReset: () {
                          _searchCtrl.clear();
                          _minUsdCtrl.clear();
                          _maxUsdCtrl.clear();
                          txCtrl.resetFilters();
                        },
                      ),
                    ],
                    const SizedBox(height: 12),

                    // Filtered Summary Strip
                    _FilteredSummaryStrip(
                      summary: summary,
                      displayCurrency: displayCurrency,
                      languageCode: lang,
                      l10n: l10n,
                    ),
                    const SizedBox(height: 12),

                    // Transactions List
                    if (txCtrl.isLoading.value && items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            l10n.loadingText,
                            style: TextStyle(color: tokens.textMuted),
                          ),
                        ),
                      )
                    else if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          l10n.emptyExpenses,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: tokens.textMuted),
                        ),
                      )
                    else
                      ...items.map(
                        (item) => _TransactionItemCard(
                          item: item,
                          displayCurrency: displayCurrency,
                          languageCode: lang,
                          l10n: l10n,
                          onConvert: () =>
                              ConvertIncomeSheet.show(context, income: item),
                          onEdit: () => EditTransactionSheet.show(
                            context,
                            transaction: item,
                          ),
                          onDelete: () async {
                            final confirmed = await _confirmDialog(
                              context,
                              l10n.confirmDelete,
                            );
                            if (!confirmed) return;
                            final ok = await txCtrl.removeTransaction(item.id);
                            if (ok && context.mounted) {
                              showAppToast(context, l10n.toastDeleted);
                            }
                          },
                          onDeleteConversion: (convId) async {
                            final confirmed = await _confirmDialog(
                              context,
                              l10n.confirmDeleteConversion,
                            );
                            if (!confirmed) return;
                            final ok = await txCtrl.removeConversion(
                              transactionId: item.id,
                              conversionId: convId,
                            );
                            if (ok && context.mounted) {
                              showAppToast(context, l10n.toastConversionDeleted);
                            }
                          },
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

class _FiltersPanel extends StatelessWidget {
  const _FiltersPanel({
    required this.filter,
    required this.languageCode,
    required this.l10n,
    required this.minUsdCtrl,
    required this.maxUsdCtrl,
    required this.txCtrl,
    required this.onReset,
  });

  final TransactionFilter filter;
  final String languageCode;
  final AppLocalizations l10n;
  final TextEditingController minUsdCtrl;
  final TextEditingController maxUsdCtrl;
  final TransactionsController txCtrl;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.glassSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Date Presets + Reset
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  GlassPillButton(
                    label: l10n.presetAll,
                    compact: true,
                    selected: filter.preset == DatePreset.all,
                    onTap: () => txCtrl.selectDatePreset(DatePreset.all),
                  ),
                  GlassPillButton(
                    label: l10n.presetToday,
                    compact: true,
                    selected: filter.preset == DatePreset.today,
                    onTap: () => txCtrl.selectDatePreset(DatePreset.today),
                  ),
                  GlassPillButton(
                    label: l10n.presetWeek,
                    compact: true,
                    selected: filter.preset == DatePreset.week,
                    onTap: () => txCtrl.selectDatePreset(DatePreset.week),
                  ),
                  GlassPillButton(
                    label: l10n.presetMonth,
                    compact: true,
                    selected: filter.preset == DatePreset.month,
                    onTap: () => txCtrl.selectDatePreset(DatePreset.month),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: onReset,
                icon: const Icon(LucideIcons.rotateCcw, size: 14),
                label: Text(l10n.resetFilters),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Multi-Select Categories Chips
          Text(
            l10n.categoryLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              GlassPillButton(
                label: l10n.allCategories,
                compact: true,
                selected: filter.categories.isEmpty,
                onTap: txCtrl.clearCategoriesFilter,
              ),
              ...TransactionCategory.values.map(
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
          const SizedBox(height: 12),

          // Currency + Sort Row
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<CurrencyCode?>(
                  initialValue: filter.currency,
                  decoration: InputDecoration(labelText: l10n.currencyLabel),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(l10n.allCurrencies),
                    ),
                    DropdownMenuItem(
                      value: CurrencyCode.usd,
                      child: Text(l10n.usdBtn),
                    ),
                    DropdownMenuItem(
                      value: CurrencyCode.syp,
                      child: Text(l10n.sypBtn),
                    ),
                  ],
                  onChanged: txCtrl.setCurrencyFilter,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<TransactionSort>(
                  initialValue: filter.sort,
                  decoration: InputDecoration(labelText: l10n.sortLabel),
                  items: [
                    DropdownMenuItem(
                      value: TransactionSort.dateDesc,
                      child: Text(l10n.sortNewest),
                    ),
                    DropdownMenuItem(
                      value: TransactionSort.dateAsc,
                      child: Text(l10n.sortOldest),
                    ),
                    DropdownMenuItem(
                      value: TransactionSort.amountDesc,
                      child: Text(l10n.sortHighest),
                    ),
                    DropdownMenuItem(
                      value: TransactionSort.amountAsc,
                      child: Text(l10n.sortLowest),
                    ),
                  ],
                  onChanged: (s) {
                    if (s != null) txCtrl.setSort(s);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // From Date / To Date
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          (filter.startDate ?? DateTime.now()).toLocal(),
                      firstDate: DateTime(1970),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      txCtrl.setStartDate(
                        DateTime.utc(picked.year, picked.month, picked.day),
                      );
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: l10n.fromDate),
                    child: Text(
                      filter.startDate != null
                          ? AppFormatters.formatUtcDate(
                              filter.startDate!,
                              languageCode: languageCode,
                            )
                          : '—',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: (filter.endDate ?? DateTime.now()).toLocal(),
                      firstDate: DateTime(1970),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      txCtrl.setEndDate(
                        DateTime.utc(picked.year, picked.month, picked.day),
                      );
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: l10n.toDate),
                    child: Text(
                      filter.endDate != null
                          ? AppFormatters.formatUtcDate(
                              filter.endDate!,
                              languageCode: languageCode,
                            )
                          : '—',
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Min USD / Max USD
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: minUsdCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (v) =>
                      txCtrl.setMinAmountUsd(double.tryParse(v.trim())),
                  decoration: InputDecoration(
                    labelText: l10n.minUsd,
                    hintText: '0',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: maxUsdCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (v) =>
                      txCtrl.setMaxAmountUsd(double.tryParse(v.trim())),
                  decoration: InputDecoration(
                    labelText: l10n.maxUsd,
                    hintText: '∞',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilteredSummaryStrip extends StatelessWidget {
  const _FilteredSummaryStrip({
    required this.summary,
    required this.displayCurrency,
    required this.languageCode,
    required this.l10n,
  });

  final FilteredSummaryEntity summary;
  final DisplayCurrencyMode displayCurrency;
  final String languageCode;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    String fmt(double usd, int syp) {
      final dual = AppFormatters.formatDualAmounts(
        usd: usd,
        syp: syp.toDouble(),
        displayMode: displayCurrency,
        languageCode: languageCode,
      );
      return displayCurrency == DisplayCurrencyMode.both
          ? '${dual.primary} (${dual.secondary})'
          : dual.primary;
    }

    final netSign = summary.netBalanceUSD > 0
        ? '+'
        : summary.netBalanceUSD < 0
            ? '−'
            : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.glassSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Wrap(
        spacing: 18,
        runSpacing: 6,
        children: [
          _StripMetric(
            label: l10n.filteredIncome,
            value: fmt(summary.totalIncomeUSD, summary.totalIncomeSYP),
            color: tokens.income,
          ),
          _StripMetric(
            label: l10n.filteredSpent,
            value: fmt(summary.totalSpentUSD, summary.totalSpentSYP),
            color: tokens.expense,
          ),
          _StripMetric(
            label: l10n.filteredNet,
            value:
                '$netSign${fmt(summary.netBalanceUSD.abs(), summary.netBalanceSYP.abs())}',
            color: tokens.primary,
          ),
        ],
      ),
    );
  }
}

class _StripMetric extends StatelessWidget {
  const _StripMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: TextStyle(fontSize: 12.5, color: context.glass.textMuted),
        ),
        LtrNumberText(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _TransactionItemCard extends StatelessWidget {
  const _TransactionItemCard({
    required this.item,
    required this.displayCurrency,
    required this.languageCode,
    required this.l10n,
    required this.onConvert,
    required this.onEdit,
    required this.onDelete,
    required this.onDeleteConversion,
  });

  final TransactionEntity item;
  final DisplayCurrencyMode displayCurrency;
  final String languageCode;
  final AppLocalizations l10n;
  final VoidCallback onConvert;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onDeleteConversion;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final accent = item.isIncome ? tokens.income : tokens.expense;
    final sign = item.isIncome ? '+' : '−';

    final String mainAmt;
    final String subAmt;
    if (item.currency == CurrencyCode.syp) {
      mainAmt =
          '$sign${AppFormatters.formatSyp(item.amountSYP, languageCode: languageCode)}';
      subAmt = '≈ ${AppFormatters.formatUsd(item.amountUSD)}';
    } else {
      mainAmt = '$sign${AppFormatters.formatUsd(item.amountUSD)}';
      subAmt = displayCurrency == DisplayCurrencyMode.usd
          ? ''
          : '≈ ${AppFormatters.formatSyp(item.amountSYP, languageCode: languageCode)}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: tokens.glassSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Start-edge 4px income/expense accent bar
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: const BorderRadiusDirectional.horizontal(
                  start: Radius.circular(16),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                item.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              CategoryPillChip(
                                category: item.category,
                                label: CategoryStyles.localizedLabel(
                                  item.category,
                                  l10n,
                                ),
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
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                                color: accent,
                              ),
                            ),
                            if (subAmt.isNotEmpty)
                              LtrNumberText(
                                subAmt,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (item.notes.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        item.notes,
                        style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                      ),
                    ],
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.calendar,
                              size: 13,
                              color: tokens.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              AppFormatters.formatUtcDate(
                                item.date,
                                languageCode: languageCode,
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.glassGradientStart,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: tokens.glassBorder),
                          ),
                          child: LtrNumberText(
                            l10n.rateTag(
                              AppFormatters.formatRate(item.exchangeRate),
                            ),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Embedded USD Income Conversions Block
                    if (item.isUsdIncome) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: tokens.glassGradientEnd,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: tokens.glassBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${l10n.convertedSummary(AppFormatters.formatUsd(item.convertedUSD), AppFormatters.formatUsd(item.amount), AppFormatters.formatSyp(item.convertedSYP, languageCode: languageCode))} · '
                              '${l10n.remainingUsdLabel(AppFormatters.formatUsd(item.remainingUSD))}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                              ),
                            ),
                            if (item.conversions.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: item.conversions.map((c) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.primarySoft,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: tokens.primary
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        LtrNumberText(
                                          '${AppFormatters.formatUsd(c.usdAmount)} @ '
                                          '${AppFormatters.formatRate(c.exchangeRate)} → '
                                          '${AppFormatters.formatSyp(c.sypAmount, languageCode: languageCode)}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: tokens.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        InkWell(
                                          onTap: () => onDeleteConversion(c.id),
                                          child: Icon(
                                            LucideIcons.x,
                                            size: 13,
                                            color: tokens.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    // Actions Row
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (item.isUsdIncome)
                          GlassPillButton(
                            label: l10n.convertActionBtn,
                            icon: LucideIcons.arrowLeftRight,
                            compact: true,
                            onTap: onConvert,
                          ),
                        GlassPillButton(
                          label: l10n.editBtn,
                          icon: LucideIcons.pencil,
                          compact: true,
                          onTap: onEdit,
                        ),
                        GlassPillButton(
                          label: l10n.deleteBtn,
                          icon: LucideIcons.trash2,
                          tintColor: tokens.danger,
                          compact: true,
                          onTap: onDelete,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
