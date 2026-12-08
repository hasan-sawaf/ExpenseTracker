import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/utils/thousands_separator_input_formatter.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/keyboard_dismiss_scope.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Spacious Liquid Glass bottom sheet for editing an existing transaction.
/// - Expenses edit Title only (no Category).
/// - Incomes edit Category only (`Salary`, `Gift`, `Other`) (no Title).
class EditTransactionSheet extends StatefulWidget {
  const EditTransactionSheet({required this.transaction, super.key});

  final TransactionEntity transaction;

  static Future<void> show(
    BuildContext context, {
    required TransactionEntity transaction,
  }) {
    return NativeBackdropFreeze.runWithFrozenBackdrop<void>(
      context,
      () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        builder: (_) => EditTransactionSheet(transaction: transaction),
      ),
    );
  }

  @override
  State<EditTransactionSheet> createState() => _EditTransactionSheetState();
}

class _EditTransactionSheetState extends State<EditTransactionSheet> {
  late final TransactionFormController _ctrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    final settingsCtrl = Get.find<AppSettingsController>();
    final sypUnit = settingsCtrl.sypDenomination;
    _ctrl = TransactionFormController(
      createTransaction: Get.find<CreateTransactionUseCase>(),
      updateTransaction: Get.find<UpdateTransactionUseCase>(),
      settingsController: settingsCtrl,
      transactionsController: Get.isRegistered<TransactionsController>()
          ? Get.find<TransactionsController>()
          : null,
    )..onInit();
    _ctrl.loadForEdit(widget.transaction);

    final isSyp = widget.transaction.currency == CurrencyCode.syp;
    final displayAmount = isSyp
        ? sypUnit.toDisplay(widget.transaction.amount)
        : widget.transaction.amount;
    _titleCtrl = TextEditingController(
      text: widget.transaction.isExpense ? widget.transaction.title : '',
    );
    _amountCtrl = TextEditingController(
      text: AppFormatters.formatInputNumber(
        displayAmount,
        allowDecimal: !isSyp || sypUnit.allowsDecimals,
      ),
    );
    _notesCtrl = TextEditingController(text: widget.transaction.notes);
  }

  void _switchCurrency(CurrencyCode next) {
    final sypUnit = Get.find<AppSettingsController>().sypDenomination;
    final currentText = AppFormatters.parseFormattedNumber(_amountCtrl.text);
    _ctrl.setCurrency(next);
    if (currentText != null && currentText > 0) {
      final allowDecimal = next == CurrencyCode.usd || sypUnit.allowsDecimals;
      _ctrl.amount.value = next == CurrencyCode.syp
          ? sypUnit.toCanonical(currentText)
          : currentText;
      final displayVal = next == CurrencyCode.syp
          ? sypUnit.toDisplay(_ctrl.amount.value)
          : _ctrl.amount.value;
      final formatted = AppFormatters.formatInputNumber(
        displayVal,
        allowDecimal: allowDecimal,
      );
      _amountCtrl.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  @override
  void dispose() {
    _ctrl.onClose();
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final settingsCtrl = Get.find<AppSettingsController>();

    return GlassSheetSurface(
      maxWidth: 520,
      maxHeightFactor: 0.90,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      child: Obx(() {
                final settings = settingsCtrl.settings.value;
                final lang = settings.locale.languageCode;
                final type = _ctrl.type.value;
                final isIncome = type == TransactionType.income;
                final currency = _ctrl.currency.value;
                final category = _ctrl.category.value;
                final date = _ctrl.date.value;
                final err = _ctrl.localizedError(
                  l10n,
                  settings.sypDenomination,
                  languageCode: lang,
                );
                final submitting = _ctrl.isSubmitting.value;
                final balanceSnap = _ctrl.availableBalanceSnapshot;
                final overBalance = _ctrl.exceedsAvailableBalance;

                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                          AppGlassIconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: LucideIcons.x,
                            sfSymbol: 'xmark',
                            tint: tokens.textMuted,
                            size: 36,
                            iconSize: 15,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      GlassSegmentedControl<TransactionType>(
                        expand: true,
                        selected: type,
                        onChanged: (next) {
                          dismissKeyboard();
                          _ctrl.setType(next);
                        },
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

                      // Expense Title ONLY OR 3 Income Categories ONLY
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        alignment: AlignmentDirectional.topCenter,
                        child: !isIncome
                            ? Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: GlassTextField(
                                  controller: _titleCtrl,
                                  label: l10n.titleLabel,
                                  hintText: l10n.titlePlaceholderExpense,
                                  prefixIcon: LucideIcons.penLine,
                                  onChanged: (v) {
                                    _ctrl.title.value = v;
                                    _ctrl.errorMessage.value = null;
                                    _ctrl.validationError.value = null;
                                  },
                                ),
                              )
                            : Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.categoryLabel,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: TransactionCategory
                                          .incomeCategories
                                          .map((cat) {
                                        final selected = cat == category;
                                        final style = CategoryStyles.of(cat);
                                        return Expanded(
                                          child: Padding(
                                            padding: EdgeInsetsDirectional.only(
                                              end: cat ==
                                                      TransactionCategory
                                                          .incomeCategories.last
                                                  ? 0
                                                  : 8,
                                            ),
                                            child: GestureDetector(
                                              onTap: () {
                                                dismissKeyboard();
                                                _ctrl.category.value = cat;
                                              },
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 160,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 10,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: selected
                                                      ? style.color.withValues(
                                                          alpha: 0.18,
                                                        )
                                                      : tokens.inputFill,
                                                  borderRadius:
                                                      BorderRadius.circular(13),
                                                  border: Border.all(
                                                    color: selected
                                                        ? style.color
                                                        : tokens
                                                            .glassBorderSubtle,
                                                    width: selected ? 1.5 : 1.0,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      style.icon,
                                                      size: 14,
                                                      color: selected
                                                          ? style.color
                                                          : tokens.textMuted,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Flexible(
                                                      child: FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Text(
                                                          CategoryStyles
                                                              .localizedLabel(
                                                            cat,
                                                            l10n,
                                                          ),
                                                          softWrap: false,
                                                          style: TextStyle(
                                                            fontSize: 12.5,
                                                            fontWeight: selected
                                                                ? FontWeight
                                                                    .w700
                                                                : FontWeight
                                                                    .w600,
                                                            color: selected
                                                                ? tokens
                                                                    .textPrimary
                                                                : tokens
                                                                    .textMuted,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              ),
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
                              hintText: (currency == CurrencyCode.usd ||
                                      settings.sypDenomination.allowsDecimals)
                                  ? '0.00'
                                  : '0',
                              keyboardType: TextInputType.numberWithOptions(
                                decimal: currency == CurrencyCode.usd ||
                                    settings.sypDenomination.allowsDecimals,
                              ),
                              inputFormatters: [
                                ThousandsSeparatorInputFormatter(
                                  allowDecimal: currency == CurrencyCode.usd ||
                                      settings.sypDenomination.allowsDecimals,
                                ),
                              ],
                              textDirection: TextDirection.ltr,
                              onChanged: (v) {
                                final parsed =
                                    AppFormatters.parseFormattedNumber(v) ?? 0;
                                _ctrl.amount.value =
                                    currency == CurrencyCode.syp
                                        ? settings.sypDenomination
                                            .toCanonical(parsed)
                                        : parsed;
                                _ctrl.errorMessage.value = null;
                                _ctrl.validationError.value = null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: GlassSegmentedControl<CurrencyCode>(
                                  expand: true,
                                  selected: currency,
                                  onChanged: _switchCurrency,
                                  segments: const [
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
                          ),
                        ],
                      ),
                      if (!isIncome && balanceSnap != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: LtrNumberText(
                            l10n.expenseAvailableLabel(
                              currency == CurrencyCode.usd
                                  ? AppFormatters.formatUsd(
                                      balanceSnap.maxSpendableUsd,
                                    )
                                  : AppFormatters.formatSyp(
                                      balanceSnap.maxSpendableSyp,
                                      languageCode: lang,
                                      sypDenomination: settings.sypDenomination,
                                    ),
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: overBalance
                                  ? tokens.danger
                                  : tokens.textMuted,
                            ),
                          ),
                        ),
                      ],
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
                        borderRadius: BorderRadius.circular(
                          GlassThemeTokens.inputRadius,
                        ),
                        onTap: () async {
                          dismissKeyboard();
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
                            child: AppGlassButton(
                              label: l10n.cancel,
                              onPressed: () => Navigator.of(context).pop(),
                              variant: AppGlassButtonVariant.glass,
                              height: 50,
                              borderRadius: 14,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: AppGlassButton(
                              label: l10n.saveChanges,
                              variant: AppGlassButtonVariant.prominent,
                              tint: tokens.primary,
                              height: 50,
                              borderRadius: 14,
                              isLoading: submitting,
                              onPressed: () async {
                                dismissKeyboard();
                                final ok = await _ctrl.submit();
                                if (ok && context.mounted) {
                                  showAppToast(
                                    context,
                                    l10n.toastUpdated,
                                  );
                                  Navigator.of(context).pop();
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
    );
  }
}
