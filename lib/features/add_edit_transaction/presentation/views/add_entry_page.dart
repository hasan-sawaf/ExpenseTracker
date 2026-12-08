import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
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
import 'package:expense_tracker/core/widgets/navigation/tab_scroll_coordinator.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 2: Focused, distraction-free Add Entry flow.
/// - Expenses: Clean Hero Amount + Title (required) + Date + Notes (no Category).
/// - Incomes: Clean Hero Amount + 3 Income Categories (Salary, Gift, Other) + Date + Notes.
class AddEntryPage extends StatefulWidget {
  const AddEntryPage({super.key});

  @override
  State<AddEntryPage> createState() => _AddEntryPageState();
}

class _AddEntryPageState extends State<AddEntryPage>
    with BranchScrollMixin<AddEntryPage> {
  @override
  int get branchIndex => 1;
  late final TransactionFormController _formCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _notesCtrl;
  final FocusNode _amountFocus = FocusNode();
  Worker? _resetWorker;
  Worker? _settingsWorker;
  SypDenomination _lastSypUnit = SypDenomination.oldSyp;

  @override
  void initState() {
    super.initState();
    _formCtrl = Get.find<TransactionFormController>();
    final settingsCtrl = Get.find<AppSettingsController>();
    _lastSypUnit = settingsCtrl.sypDenomination;
    final currency = _formCtrl.currency.value;
    final allowDecimal =
        currency == CurrencyCode.usd || _lastSypUnit.allowsDecimals;
    final initialDisplay = currency == CurrencyCode.syp
        ? _lastSypUnit.toDisplay(_formCtrl.amount.value)
        : _formCtrl.amount.value;
    _titleCtrl = TextEditingController(text: _formCtrl.title.value);
    _amountCtrl = TextEditingController(
      text: initialDisplay > 0
          ? AppFormatters.formatInputNumber(
              initialDisplay,
              allowDecimal: allowDecimal,
            )
          : '',
    );
    _notesCtrl = TextEditingController(text: _formCtrl.notes.value);

    _resetWorker = ever(_formCtrl.formResetNonce, (_) => _syncControllers());
    _settingsWorker = ever(settingsCtrl.settings, (next) {
      if (next.sypDenomination != _lastSypUnit) {
        _lastSypUnit = next.sypDenomination;
        if (_formCtrl.currency.value == CurrencyCode.syp &&
            _formCtrl.amount.value > 0) {
          final formatted = AppFormatters.formatInputNumber(
            _lastSypUnit.toDisplay(_formCtrl.amount.value),
            allowDecimal: _lastSypUnit.allowsDecimals,
          );
          _amountCtrl.value = TextEditingValue(
            text: formatted,
            selection: TextSelection.collapsed(offset: formatted.length),
          );
        }
      }
    });
  }

  void _syncControllers() {
    if (_titleCtrl.text != _formCtrl.title.value) {
      _titleCtrl.text = _formCtrl.title.value;
    }
    if (_formCtrl.amount.value == 0 && _amountCtrl.text.isNotEmpty) {
      _amountCtrl.text = '';
    }
    if (_notesCtrl.text != _formCtrl.notes.value) {
      _notesCtrl.text = _formCtrl.notes.value;
    }
  }

  void _switchCurrency(CurrencyCode next) {
    final sypUnit = Get.find<AppSettingsController>().sypDenomination;
    final currentText = AppFormatters.parseFormattedNumber(_amountCtrl.text);
    _formCtrl.setCurrency(next);
    if (currentText != null && currentText > 0) {
      final allowDecimal = next == CurrencyCode.usd || sypUnit.allowsDecimals;
      _formCtrl.amount.value = next == CurrencyCode.syp
          ? sypUnit.toCanonical(currentText)
          : currentText;
      final displayVal = next == CurrencyCode.syp
          ? sypUnit.toDisplay(_formCtrl.amount.value)
          : _formCtrl.amount.value;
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
    _resetWorker?.dispose();
    _settingsWorker?.dispose();
    _amountFocus.dispose();
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BuildContext context) async {
    dismissKeyboard();
    final picked = await NativeBackdropFreeze.runWithFrozenBackdrop<DateTime>(
      context,
      () => showDatePicker(
        context: context,
        initialDate: _formCtrl.date.value.toLocal(),
        firstDate: DateTime(1970),
        lastDate: DateTime(2100),
      ),
    );
    if (picked != null) {
      _formCtrl.date.value = DateTime.utc(
        picked.year,
        picked.month,
        picked.day,
      );
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final settingsCtrl = Get.find<AppSettingsController>();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          controller: branchScrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 112),
          children: [
            Obx(() {
              final settings = settingsCtrl.settings.value;
              final lang = settings.locale.languageCode;
              final type = _formCtrl.type.value;
              final currency = _formCtrl.currency.value;
              final category = _formCtrl.category.value;
              final date = _formCtrl.date.value;
              final err = _formCtrl.localizedError(
                l10n,
                settings.sypDenomination,
                languageCode: lang,
              );
              final submitting = _formCtrl.isSubmitting.value;
              final balanceSnap = _formCtrl.availableBalanceSnapshot;
              final overBalance = _formCtrl.exceedsAvailableBalance;

              final isIncome = type == TransactionType.income;
              final accent = isIncome ? tokens.income : tokens.expense;
              final heroBg = isIncome ? tokens.incomeBg : tokens.expenseBg;
              final heroBorder =
                  isIncome ? tokens.incomeBorder : tokens.expenseBorder;

              final nowUtc = DateTime.now().toUtc();
              final isToday = _isSameDay(date, nowUtc);
              final isYesterday = _isSameDay(
                date,
                nowUtc.subtract(const Duration(days: 1)),
              );
              final isCustomDate = !isToday && !isYesterday;

              return GlassCard(
                padding: const EdgeInsets.all(20),
                borderRadius: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Expense / Income Segmented Pill
                    GlassSegmentedControl<TransactionType>(
                      expand: true,
                      selected: type,
                      onChanged: (next) {
                        dismissKeyboard();
                        _formCtrl.setType(next);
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
                    const SizedBox(height: 16),

                    // 2. Hero Amount Card with Inline Currency Switch & Expandable Rate
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                      decoration: BoxDecoration(
                        color: heroBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: heroBorder),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text(
                                l10n.amountLabel,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textMuted,
                                ),
                              ),
                              const Spacer(),
                              GlassSegmentedControl<CurrencyCode>(
                                selected: currency,
                                onChanged: _switchCurrency,
                                compact: true,
                                width: 116,
                                selectedColor: accent,
                                directionLocked: true,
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
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFieldTapRegion(
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: TextField(
                                controller: _amountCtrl,
                                focusNode: _amountFocus,
                                keyboardType: TextInputType.numberWithOptions(
                                  decimal: currency == CurrencyCode.usd ||
                                      settings.sypDenomination.allowsDecimals,
                                ),
                                inputFormatters: [
                                  ThousandsSeparatorInputFormatter(
                                    allowDecimal:
                                        currency == CurrencyCode.usd ||
                                            settings
                                                .sypDenomination.allowsDecimals,
                                  ),
                                ],
                                textInputAction: TextInputAction.done,
                                textAlign: TextAlign.center,
                                onTapOutside: (_) =>
                                    dismissKeyboard(node: _amountFocus),
                                onSubmitted: (_) =>
                                    dismissKeyboard(node: _amountFocus),
                                onChanged: (v) {
                                  final parsed =
                                      AppFormatters.parseFormattedNumber(v) ??
                                          0;
                                  _formCtrl.amount.value =
                                      currency == CurrencyCode.syp
                                          ? settings.sypDenomination
                                              .toCanonical(parsed)
                                          : parsed;
                                  _formCtrl.errorMessage.value = null;
                                  _formCtrl.validationError.value = null;
                                },
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamilyFor(
                                    isArabic: settings.isArabic,
                                  ),
                                  fontFamilyFallback:
                                      AppTheme.fontFamilyFallbackFor(
                                    isArabic: settings.isArabic,
                                  ),
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                  color: accent,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                                cursorColor: accent,
                                decoration: InputDecoration(
                                  hintText: (currency == CurrencyCode.usd ||
                                          settings
                                              .sypDenomination.allowsDecimals)
                                      ? '0.00'
                                      : '0',
                                  hintStyle: TextStyle(
                                    fontFamily: AppTheme.fontFamilyFor(
                                      isArabic: settings.isArabic,
                                    ),
                                    fontFamilyFallback:
                                        AppTheme.fontFamilyFallbackFor(
                                      isArabic: settings.isArabic,
                                    ),
                                    fontSize: 34,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        tokens.hintColor.withValues(alpha: 0.7),
                                  ),
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                ),
                              ),
                            ),
                          ),
                          if (!isIncome && balanceSnap != null) ...[
                            const SizedBox(height: 6),
                            _ExpenseAvailableBalanceBanner(
                              hasIncome: balanceSnap.hasIncome,
                              hasAvailable: balanceSnap.hasAvailableBalance,
                              isOverLimit: overBalance,
                              maxUsd: balanceSnap.maxSpendableUsd,
                              maxSyp: balanceSnap.maxSpendableSyp,
                              currency: currency,
                              sypDenomination: settings.sypDenomination,
                              languageCode: lang,
                              l10n: l10n,
                              onSwitchToIncome: () {
                                dismissKeyboard();
                                _formCtrl.setType(TransactionType.income);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),

                    // 3. Expense Title ONLY (for Expense) OR 3 Income Categories ONLY (for Income)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      alignment: AlignmentDirectional.topCenter,
                      child: !isIncome
                          ? Padding(
                              padding: const EdgeInsets.only(top: 18),
                              child: GlassTextField(
                                controller: _titleCtrl,
                                label: l10n.titleLabel,
                                hintText: l10n.titlePlaceholderExpense,
                                prefixIcon: LucideIcons.penLine,
                                showClearButton: true,
                                textInputAction: TextInputAction.next,
                                onChanged: (v) {
                                  _formCtrl.title.value = v;
                                  _formCtrl.errorMessage.value = null;
                                  _formCtrl.validationError.value = null;
                                },
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.only(top: 18),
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
                                  const SizedBox(height: 9),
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
                                              _formCtrl.category.value = cat;
                                            },
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 180,
                                              ),
                                              curve: Curves.easeOutCubic,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 11,
                                              ),
                                              decoration: BoxDecoration(
                                                color: selected
                                                    ? style.color
                                                        .withValues(alpha: 0.18)
                                                    : tokens.inputFill,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: selected
                                                      ? style.color
                                                      : tokens
                                                          .glassBorderSubtle,
                                                  width: selected ? 1.6 : 1.0,
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    style.icon,
                                                    size: 15,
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
                                                          fontSize: 13,
                                                          fontWeight: selected
                                                              ? FontWeight.w700
                                                              : FontWeight.w600,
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
                    const SizedBox(height: 18),

                    // 4. Quick Date Pills (Responsive Wrap — never truncates "Yesterday")
                    Text(
                      l10n.dateLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _DateQuickPill(
                          label: l10n.todayBtn,
                          selected: isToday,
                          onTap: () {
                            dismissKeyboard();
                            _formCtrl.setQuickDate(yesterday: false);
                          },
                        ),
                        _DateQuickPill(
                          label: l10n.yesterdayBtn,
                          selected: isYesterday,
                          onTap: () {
                            dismissKeyboard();
                            _formCtrl.setQuickDate(yesterday: true);
                          },
                        ),
                        _DateQuickPill(
                          icon: LucideIcons.calendar,
                          label: isCustomDate
                              ? AppFormatters.formatUtcDate(
                                  date,
                                  languageCode: lang,
                                )
                              : l10n.pickDateBtn,
                          selected: isCustomDate,
                          onTap: () => _pickDate(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 5. Notes Input
                    GlassTextField(
                      controller: _notesCtrl,
                      label: '${l10n.notesLabel} ${l10n.optionalTag}',
                      hintText: l10n.notesPlaceholder,
                      prefixIcon: LucideIcons.fileText,
                      minLines: 2,
                      maxLines: 3,
                      maxLength: AppConstants.maxTransactionNotesLength,
                      onChanged: (v) => _formCtrl.notes.value = v,
                    ),

                    if (err != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.dangerBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: tokens.danger.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.circleAlert,
                              size: 16,
                              color: tokens.danger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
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
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // 7. Full-Width 54px Primary Submit Button
                    AppGlassButton(
                      label: isIncome
                          ? l10n.saveIncomeBtn
                          : l10n.saveExpenseBtn,
                      icon: LucideIcons.check,
                      variant: AppGlassButtonVariant.prominent,
                      tint: isIncome ? tokens.income : tokens.primary,
                      height: 54,
                      fontSize: 15.5,
                      isLoading: submitting,
                      onPressed: () async {
                        dismissKeyboard();
                        final ok = await _formCtrl.submit();
                        if (ok && context.mounted) {
                          showAppToast(context, l10n.toastAdded);
                        }
                      },
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _ExpenseAvailableBalanceBanner extends StatelessWidget {
  const _ExpenseAvailableBalanceBanner({
    required this.hasIncome,
    required this.hasAvailable,
    required this.isOverLimit,
    required this.maxUsd,
    required this.maxSyp,
    required this.currency,
    required this.sypDenomination,
    required this.languageCode,
    required this.l10n,
    required this.onSwitchToIncome,
  });

  final bool hasIncome;
  final bool hasAvailable;
  final bool isOverLimit;
  final double maxUsd;
  final int maxSyp;
  final CurrencyCode currency;
  final SypDenomination sypDenomination;
  final String languageCode;
  final AppLocalizations l10n;
  final VoidCallback onSwitchToIncome;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    if (!hasIncome || !hasAvailable) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: tokens.danger.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tokens.danger.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: [
            Icon(
              LucideIcons.circleAlert,
              size: 15,
              color: tokens.danger,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasIncome
                    ? l10n.expenseFullySpentHint
                    : l10n.expenseNoIncomeHint,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: tokens.danger,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onSwitchToIncome,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: tokens.income.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: tokens.income.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  l10n.expenseSwitchToIncomeBtn,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.income,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final primaryAmount = currency == CurrencyCode.usd
        ? AppFormatters.formatUsd(maxUsd)
        : AppFormatters.formatSyp(
            maxSyp,
            languageCode: languageCode,
            sypDenomination: sypDenomination,
          );
    final secondaryAmount = currency == CurrencyCode.usd
        ? AppFormatters.formatSyp(
            maxSyp,
            languageCode: languageCode,
            sypDenomination: sypDenomination,
          )
        : AppFormatters.formatUsd(maxUsd);

    final fgColor = isOverLimit ? tokens.danger : tokens.textMuted;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: LtrNumberText(
            '${l10n.expenseAvailableLabel(primaryAmount)} (≈ $secondaryAmount)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: isOverLimit ? FontWeight.w700 : FontWeight.w600,
              color: fgColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _DateQuickPill extends StatelessWidget {
  const _DateQuickPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: selected ? tokens.primarySoft : tokens.inputFill,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? tokens.primary : tokens.glassBorderSubtle,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? tokens.primary : tokens.textMuted,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              softWrap: false,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? tokens.primary : tokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
