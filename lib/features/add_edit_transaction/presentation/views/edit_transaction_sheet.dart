import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Spacious Liquid Glass bottom sheet for editing an existing transaction.
class EditTransactionSheet extends StatefulWidget {
  const EditTransactionSheet({required this.transaction, super.key});

  final TransactionEntity transaction;

  static Future<void> show(
    BuildContext context, {
    required TransactionEntity transaction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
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

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: MediaQuery.sizeOf(context).height * 0.90,
          ),
          child: GlassCard(
            enableBlur: true,
            blurSigma: 14,
            borderRadius: GlassThemeTokens.modalRadius,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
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
                            l10n.editTransaction,
                            style: TextStyle(
                              fontSize: 18.5,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(LucideIcons.x, color: tokens.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    GlassSegmentedControl<TransactionType>(
                      expand: true,
                      selected: type,
                      onChanged: _ctrl.setType,
                      segments: [
                        GlassSegment(
                          value: TransactionType.expense,
                          label: l10n.typeExpense,
                          icon: LucideIcons.arrowDownLeft,
                          activeColor: tokens.expense,
                        ),
                        GlassSegment(
                          value: TransactionType.income,
                          label: l10n.typeIncome,
                          icon: LucideIcons.arrowUpRight,
                          activeColor: tokens.income,
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      alignment: AlignmentDirectional.topCenter,
                      child: type == TransactionType.expense
                          ? Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: GlassTextField(
                                controller: _titleCtrl,
                                label: l10n.titleLabel,
                                hintText: l10n.titlePlaceholderExpense,
                                prefixIcon: LucideIcons.penLine,
                                onChanged: (v) => _ctrl.title.value = v,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          flex: 3,
                          child: GlassTextField(
                            controller: _amountCtrl,
                            label: l10n.amountLabel,
                            hintText: '0.00',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            textDirection: TextDirection.ltr,
                            onChanged: (v) => _ctrl.amount.value =
                                double.tryParse(v.trim()) ?? 0,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: GlassSegmentedControl<CurrencyCode>(
                              expand: true,
                              selected: currency,
                              onChanged: _ctrl.setCurrency,
                              segments: [
                                GlassSegment(
                                  value: CurrencyCode.usd,
                                  label: 'USD',
                                ),
                                GlassSegment(
                                  value: CurrencyCode.syp,
                                  label: 'SYP',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    GlassTextField(
                      controller: _rateCtrl,
                      label: l10n.exchangeRateLabel,
                      hintText: '15000',
                      prefixIcon: LucideIcons.arrowLeftRight,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: false,
                      ),
                      textDirection: TextDirection.ltr,
                      onChanged: (v) => _ctrl.exchangeRate.value =
                          double.tryParse(v.trim()) ?? 0,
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
                    const SizedBox(height: 14),

                    // 1-Tap Category Chips
                    Text(
                      l10n.categoryLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: categories.map((cat) {
                        final selected = cat == category;
                        final style = CategoryStyles.of(cat);
                        return GestureDetector(
                          onTap: () => _ctrl.category.value = cat,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? style.color.withValues(alpha: 0.18)
                                  : tokens.inputFill,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: selected
                                    ? style.color
                                    : tokens.glassBorderSubtle,
                                width: selected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  style.icon,
                                  size: 14,
                                  color: selected
                                      ? style.color
                                      : tokens.textMuted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  CategoryStyles.localizedLabel(cat, l10n),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: selected
                                        ? tokens.textPrimary
                                        : tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    // Date Picker Row
                    Text(
                      l10n.dateLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 7),
                    InkWell(
                      borderRadius:
                          BorderRadius.circular(GlassThemeTokens.inputRadius),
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
                      child: Container(
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: tokens.inputFill,
                          borderRadius: BorderRadius.circular(
                            GlassThemeTokens.inputRadius,
                          ),
                          border: Border.all(color: tokens.glassBorderSubtle),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.calendar,
                              size: 16,
                              color: tokens.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                AppFormatters.formatUtcDate(
                                  date,
                                  languageCode: lang,
                                ),
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    GlassTextField(
                      controller: _notesCtrl,
                      label: '${l10n.notesLabel} ${l10n.optionalTag}',
                      hintText: l10n.notesPlaceholder,
                      prefixIcon: LucideIcons.fileText,
                      minLines: 2,
                      maxLines: 3,
                      maxLength: AppConstants.maxTransactionNotesLength,
                      onChanged: (v) => _ctrl.notes.value = v,
                    ),

                    if (err != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        err,
                        style: TextStyle(
                          color: tokens.danger,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: tokens.glassBorderSubtle,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(l10n.cancel),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 50,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: submitting
                                  ? null
                                  : () async {
                                      final ok = await _ctrl.submit();
                                      if (ok && context.mounted) {
                                        showAppToast(
                                          context,
                                          l10n.toastUpdated,
                                        );
                                        Navigator.of(context).pop();
                                      }
                                    },
                              child: submitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      l10n.saveChanges,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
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
