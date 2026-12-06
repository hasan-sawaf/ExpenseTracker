import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 2: Add Transaction form (with conditional immediate USD -> SYP conversion)
/// alongside the Recent Entries card.
class AddEntryPage extends StatefulWidget {
  const AddEntryPage({super.key});

  @override
  State<AddEntryPage> createState() => _AddEntryPageState();
}

class _AddEntryPageState extends State<AddEntryPage> {
  late final TransactionFormController _formCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _initConvUsdCtrl;
  late final TextEditingController _initConvRateCtrl;
  late final TextEditingController _notesCtrl;
  Worker? _resetWorker;

  @override
  void initState() {
    super.initState();
    _formCtrl = Get.find<TransactionFormController>();
    _titleCtrl = TextEditingController(text: _formCtrl.title.value);
    _amountCtrl = TextEditingController(
      text: _formCtrl.amount.value > 0 ? _formCtrl.amount.value.toString() : '',
    );
    _rateCtrl = TextEditingController(
      text: _formCtrl.exchangeRate.value.round().toString(),
    );
    _initConvUsdCtrl = TextEditingController(
      text: _formCtrl.initialConvertUsd.value > 0
          ? _formCtrl.initialConvertUsd.value.toString()
          : '',
    );
    _initConvRateCtrl = TextEditingController(
      text: _formCtrl.initialConvertRate.value.round().toString(),
    );
    _notesCtrl = TextEditingController(text: _formCtrl.notes.value);

    _resetWorker = ever(_formCtrl.formResetNonce, (_) => _syncControllers());
  }

  void _syncControllers() {
    if (_titleCtrl.text != _formCtrl.title.value) {
      _titleCtrl.text = _formCtrl.title.value;
    }
    final amtStr = _formCtrl.amount.value > 0
        ? _formCtrl.amount.value.toString()
        : '';
    if (_amountCtrl.text != amtStr && _formCtrl.amount.value == 0) {
      _amountCtrl.text = '';
    }
    _rateCtrl.text = _formCtrl.exchangeRate.value.round().toString();
    _initConvUsdCtrl.text = _formCtrl.initialConvertUsd.value > 0
        ? _formCtrl.initialConvertUsd.value.toString()
        : '';
    _initConvRateCtrl.text =
        _formCtrl.initialConvertRate.value.round().toString();
    if (_notesCtrl.text != _formCtrl.notes.value) {
      _notesCtrl.text = _formCtrl.notes.value;
    }
  }

  @override
  void dispose() {
    _resetWorker?.dispose();
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _rateCtrl.dispose();
    _initConvUsdCtrl.dispose();
    _initConvRateCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _formCtrl.date.value.toLocal(),
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      _formCtrl.date.value = DateTime.utc(
        picked.year,
        picked.month,
        picked.day,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final settingsCtrl = Get.find<AppSettingsController>();
    final txCtrl = Get.find<TransactionsController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoCols = constraints.maxWidth >= AppConstants.tabletGridBreakpoint;

        final formCard = Obx(() {
          final lang = settingsCtrl.languageCode;
          final type = _formCtrl.type.value;
          final currency = _formCtrl.currency.value;
          final category = _formCtrl.category.value;
          final date = _formCtrl.date.value;
          final showInitConv = _formCtrl.showInitialConvertBox;
          final initConvOn = _formCtrl.initialConvertEnabled.value;
          final eqVal = _formCtrl.equivalentPreviewValue;
          final initConvSyp = _formCtrl.initialConvertSypPreview;
          final err = _formCtrl.errorMessage.value;
          final submitting = _formCtrl.isSubmitting.value;
          final categories = TransactionCategory.forType(type);

          return GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.addTransaction,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.addPageSubtitle,
                  style: TextStyle(fontSize: 13, color: tokens.textMuted),
                ),
                const SizedBox(height: 16),

                // Expense / Income Toggle
                GlassSegmentedControl<TransactionType>(
                  expand: true,
                  selected: type,
                  onChanged: _formCtrl.setType,
                  segments: [
                    GlassSegment(
                      value: TransactionType.expense,
                      label: l10n.typeExpense,
                      icon: LucideIcons.minus,
                      activeColor: tokens.expense,
                    ),
                    GlassSegment(
                      value: TransactionType.income,
                      label: l10n.typeIncome,
                      icon: LucideIcons.plus,
                      activeColor: tokens.income,
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Title
                TextField(
                  controller: _titleCtrl,
                  onChanged: (v) => _formCtrl.title.value = v,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.titleLabel,
                    hintText: type == TransactionType.income
                        ? l10n.titlePlaceholderIncome
                        : l10n.titlePlaceholderExpense,
                  ),
                ),
                const SizedBox(height: 12),

                // Amount + Currency Toggle
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (v) => _formCtrl.amount.value =
                            double.tryParse(v.trim()) ?? 0,
                        decoration: InputDecoration(
                          labelText: l10n.amountLabel,
                          hintText: '0',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: GlassSegmentedControl<CurrencyCode>(
                          expand: true,
                          selected: currency,
                          onChanged: _formCtrl.setCurrency,
                          segments: [
                            GlassSegment(
                              value: CurrencyCode.usd,
                              label: l10n.usdBtn,
                            ),
                            GlassSegment(
                              value: CurrencyCode.syp,
                              label: l10n.sypBtn,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Day's Exchange Rate + Live Equivalent Preview
                TextField(
                  controller: _rateCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                  ),
                  onChanged: (v) => _formCtrl.exchangeRate.value =
                      double.tryParse(v.trim()) ?? 0,
                  decoration: InputDecoration(
                    labelText: l10n.exchangeRateLabel,
                  ),
                ),
                if (eqVal != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${l10n.equivalentPrefix} '
                    '${currency == CurrencyCode.syp ? AppFormatters.formatUsd(eqVal) : AppFormatters.formatSyp(eqVal, languageCode: lang)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.primary,
                    ),
                  ),
                ],

                // Conditional Immediate USD -> SYP Conversion Box
                if (showInitConv) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tokens.incomeBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: tokens.incomeBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InkWell(
                          onTap: () =>
                              _formCtrl.toggleInitialConvert(!initConvOn),
                          child: Row(
                            children: [
                              Checkbox(
                                value: initConvOn,
                                activeColor: tokens.income,
                                onChanged: (v) =>
                                    _formCtrl.toggleInitialConvert(v ?? false),
                              ),
                              Expanded(
                                child: Text(
                                  l10n.initialConvertToggle,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.income,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (initConvOn) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            children: [
                              GlassPillButton(
                                label: '25%',
                                compact: true,
                                onTap: () =>
                                    _formCtrl.setInitialConvertPercent(0.25),
                              ),
                              GlassPillButton(
                                label: '50%',
                                compact: true,
                                onTap: () =>
                                    _formCtrl.setInitialConvertPercent(0.50),
                              ),
                              GlassPillButton(
                                label: '100%',
                                compact: true,
                                onTap: () =>
                                    _formCtrl.setInitialConvertPercent(1.0),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _initConvUsdCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  onChanged: (v) =>
                                      _formCtrl.initialConvertUsd.value =
                                          double.tryParse(v.trim()) ?? 0,
                                  decoration: InputDecoration(
                                    labelText: l10n.initialConvertAmountLabel,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _initConvRateCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: false,
                                  ),
                                  onChanged: (v) =>
                                      _formCtrl.initialConvertRate.value =
                                          double.tryParse(v.trim()) ?? 0,
                                  decoration: InputDecoration(
                                    labelText: l10n.initialConvertRateLabel,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (initConvSyp != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              l10n.initialConvertSummary(
                                AppFormatters.formatUsd(
                                  _formCtrl.initialConvertUsd.value,
                                ),
                                AppFormatters.formatSyp(
                                  initConvSyp,
                                  languageCode: lang,
                                ),
                                AppFormatters.formatUsd(
                                  _formCtrl.initialConvertRemainingUsd,
                                ),
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: tokens.primary,
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Category Dropdown with Colored Lucide Icons
                DropdownButtonFormField<TransactionCategory>(
                  initialValue: categories.contains(category)
                      ? category
                      : categories.first,
                  decoration: InputDecoration(labelText: l10n.categoryLabel),
                  items: categories.map((cat) {
                    return DropdownMenuItem(
                      value: cat,
                      child: Row(
                        children: [
                          CategoryIconBadge(
                            category: cat,
                            size: 22,
                            iconSize: 13,
                          ),
                          const SizedBox(width: 8),
                          Text(CategoryStyles.localizedLabel(cat, l10n)),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (cat) {
                    if (cat != null) _formCtrl.category.value = cat;
                  },
                ),
                const SizedBox(height: 12),

                // Date Row + Today / Yesterday Quick Pills
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _pickDate(context),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: l10n.dateLabel,
                            suffixIcon: const Icon(
                              LucideIcons.calendar,
                              size: 16,
                            ),
                          ),
                          child: Text(
                            AppFormatters.formatUtcDate(
                              date,
                              languageCode: lang,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GlassPillButton(
                      label: l10n.todayBtn,
                      compact: true,
                      onTap: () => _formCtrl.setQuickDate(yesterday: false),
                    ),
                    const SizedBox(width: 6),
                    GlassPillButton(
                      label: l10n.yesterdayBtn,
                      compact: true,
                      onTap: () => _formCtrl.setQuickDate(yesterday: true),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Notes
                TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  minLines: 2,
                  maxLength: AppConstants.maxTransactionNotesLength,
                  onChanged: (v) => _formCtrl.notes.value = v,
                  decoration: InputDecoration(
                    labelText: '${l10n.notesLabel} ${l10n.optionalTag}',
                    hintText: l10n.notesPlaceholder,
                    counterText: '',
                  ),
                ),

                if (err != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tokens.dangerBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: tokens.danger.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      err,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: tokens.danger,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Full-Width Submit Button
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: type == TransactionType.income
                        ? tokens.income
                        : tokens.primary,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: submitting
                      ? null
                      : () async {
                          final ok = await _formCtrl.submit();
                          if (ok && context.mounted) {
                            FocusScope.of(context).unfocus();
                            showAppToast(context, l10n.toastAdded);
                          }
                        },
                  icon: submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(LucideIcons.plus, size: 17),
                  label: Text(
                    type == TransactionType.income
                        ? l10n.saveIncomeBtn
                        : l10n.saveExpenseBtn,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          );
        });

        final recentCard = Obx(() {
          final lang = settingsCtrl.languageCode;
          final recent = txCtrl.recentEntries;

          return GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.recentAdditionsTitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                    ),
                    TextButton.icon(
                      onPressed: () => context.go(AppRoutes.transactions),
                      icon: Text(l10n.viewAllTransactionsBtn),
                      label: const Icon(LucideIcons.chevronRight, size: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (recent.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      l10n.emptyExpenses,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  )
                else
                  ...recent.map((item) {
                    final sign = item.isIncome ? '+' : '−';
                    final amtText = item.currency == CurrencyCode.syp
                        ? '$sign${AppFormatters.formatSyp(item.amountSYP, languageCode: lang)}'
                        : '$sign${AppFormatters.formatUsd(item.amountUSD)}';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.glassSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tokens.glassBorder),
                      ),
                      child: Row(
                        children: [
                          CategoryIconBadge(category: item.category),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                Text(
                                  AppFormatters.formatUtcDate(
                                    item.date,
                                    languageCode: lang,
                                  ),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          LtrNumberText(
                            amtText,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: item.isIncome
                                  ? tokens.income
                                  : tokens.expense,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          );
        });

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 104),
              children: twoCols
                  ? [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 520, child: formCard),
                          const SizedBox(width: 16),
                          Expanded(child: recentCard),
                        ],
                      ),
                    ]
                  : [
                      formCard,
                      const SizedBox(height: 16),
                      recentCard,
                    ],
            ),
          ),
        );
      },
    );
  }
}
