import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Liquid Glass bottom sheet for editing an existing transaction.
class EditTransactionSheet extends StatefulWidget {
  const EditTransactionSheet({required this.transaction, super.key});

  final TransactionEntity transaction;

  static Future<void> show(
    BuildContext context, {
    required TransactionEntity transaction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EditTransactionSheet(transaction: transaction),
    );
  }

  @override
  State<EditTransactionSheet> createState() => _EditTransactionSheetState();
}

class _EditTransactionSheetState extends State<EditTransactionSheet> {
  late final TransactionFormController _ctrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TransactionFormController(
      createTransaction: Get.find<CreateTransactionUseCase>(),
      updateTransaction: Get.find<UpdateTransactionUseCase>(),
      settingsController: Get.find<AppSettingsController>(),
    )..onInit();
    _ctrl.loadForEdit(widget.transaction);

    _titleCtrl = TextEditingController(text: widget.transaction.title);
    _amountCtrl = TextEditingController(
      text: widget.transaction.amount.toString(),
    );
    _rateCtrl = TextEditingController(
      text: widget.transaction.exchangeRate.round().toString(),
    );
    _notesCtrl = TextEditingController(text: widget.transaction.notes);
  }

  @override
  void dispose() {
    _ctrl.onClose();
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _rateCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final lang = Get.find<AppSettingsController>().languageCode;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 24, 12, bottomInset + 14),
      child: GlassCard(
        borderRadius: GlassThemeTokens.modalRadius,
        child: Obx(() {
          final type = _ctrl.type.value;
          final currency = _ctrl.currency.value;
          final category = _ctrl.category.value;
          final date = _ctrl.date.value;
          final eqVal = _ctrl.equivalentPreviewValue;
          final err = _ctrl.errorMessage.value;
          final submitting = _ctrl.isSubmitting.value;
          final categories = TransactionCategory.forType(type);

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.editTransaction,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(LucideIcons.x, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GlassSegmentedControl<TransactionType>(
                  expand: true,
                  selected: type,
                  onChanged: _ctrl.setType,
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
                const SizedBox(height: 12),
                TextField(
                  controller: _titleCtrl,
                  onChanged: (v) => _ctrl.title.value = v,
                  decoration: InputDecoration(labelText: l10n.titleLabel),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (v) =>
                            _ctrl.amount.value = double.tryParse(v.trim()) ?? 0,
                        decoration: InputDecoration(labelText: l10n.amountLabel),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: GlassSegmentedControl<CurrencyCode>(
                        expand: true,
                        selected: currency,
                        onChanged: _ctrl.setCurrency,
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
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _rateCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                  ),
                  onChanged: (v) => _ctrl.exchangeRate.value =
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
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tokens.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<TransactionCategory>(
                  initialValue: categories.contains(category)
                      ? category
                      : categories.first,
                  decoration: InputDecoration(labelText: l10n.categoryLabel),
                  items: categories
                      .map(
                        (cat) => DropdownMenuItem(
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
                        ),
                      )
                      .toList(),
                  onChanged: (cat) {
                    if (cat != null) _ctrl.category.value = cat;
                  },
                ),
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date.toLocal(),
                      firstDate: DateTime(1970),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      _ctrl.date.value = DateTime.utc(
                        picked.year,
                        picked.month,
                        picked.day,
                      );
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: l10n.dateLabel,
                      suffixIcon: const Icon(LucideIcons.calendar, size: 16),
                    ),
                    child: Text(
                      AppFormatters.formatUtcDate(date, languageCode: lang),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notesCtrl,
                  minLines: 2,
                  maxLines: 3,
                  maxLength: AppConstants.maxTransactionNotesLength,
                  onChanged: (v) => _ctrl.notes.value = v,
                  decoration: InputDecoration(
                    labelText: l10n.notesLabel,
                    counterText: '',
                  ),
                ),
                if (err != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    err,
                    style: TextStyle(color: tokens.danger, fontSize: 12.5),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.cancel),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.primary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: submitting
                          ? null
                          : () async {
                              final ok = await _ctrl.submit();
                              if (ok && context.mounted) {
                                showAppToast(context, l10n.toastUpdated);
                                Navigator.of(context).pop();
                              }
                            },
                      child: Text(l10n.saveChanges),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
