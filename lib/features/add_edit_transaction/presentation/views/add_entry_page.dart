import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/utils/thousands_separator_input_formatter.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/keyboard_dismiss_scope.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 2: Focused, distraction-free Add Entry flow.
/// - Expenses: Clean Hero Amount + Title (required) + Date + Notes (no Category).
/// - Incomes: Clean Hero Amount + 3 Income Categories (Salary, Gift, Other) + Date +
///   optional USD -> SYP partial exchange (requiring exchanged USD + actual rate) + Notes.
class AddEntryPage extends StatefulWidget {
  const AddEntryPage({super.key});

  @override
  State<AddEntryPage> createState() => _AddEntryPageState();
}

class _AddEntryPageState extends State<AddEntryPage> {
  late final TransactionFormController _formCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _initConvUsdCtrl;
  late final TextEditingController _initConvRateCtrl;
  late final TextEditingController _notesCtrl;
  final FocusNode _amountFocus = FocusNode();
  Worker? _resetWorker;

  @override
  void initState() {
    super.initState();
    _formCtrl = Get.find<TransactionFormController>();
    final isUsd = _formCtrl.currency.value == CurrencyCode.usd;
    _titleCtrl = TextEditingController(text: _formCtrl.title.value);
    _amountCtrl = TextEditingController(
      text: _formCtrl.amount.value > 0
          ? AppFormatters.formatInputNumber(
              _formCtrl.amount.value,
              allowDecimal: isUsd,
            )
          : '',
    );
    _initConvUsdCtrl = TextEditingController(
      text: _formCtrl.initialConvertUsd.value > 0
          ? AppFormatters.formatInputNumber(
              _formCtrl.initialConvertUsd.value,
              allowDecimal: true,
            )
          : '',
    );
    _initConvRateCtrl = TextEditingController(
      text: _formCtrl.initialConvertRate.value > 0
          ? AppFormatters.formatInputNumber(
              _formCtrl.initialConvertRate.value,
              allowDecimal: false,
            )
          : '',
    );
    _notesCtrl = TextEditingController(text: _formCtrl.notes.value);

    _resetWorker = ever(_formCtrl.formResetNonce, (_) => _syncControllers());
  }

  void _syncControllers() {
    if (_titleCtrl.text != _formCtrl.title.value) {
      _titleCtrl.text = _formCtrl.title.value;
    }
    if (_formCtrl.amount.value == 0 && _amountCtrl.text.isNotEmpty) {
      _amountCtrl.text = '';
    }
    _initConvUsdCtrl.text = _formCtrl.initialConvertUsd.value > 0
        ? AppFormatters.formatInputNumber(
            _formCtrl.initialConvertUsd.value,
            allowDecimal: true,
          )
        : '';
    _initConvRateCtrl.text = _formCtrl.initialConvertRate.value > 0
        ? AppFormatters.formatInputNumber(
            _formCtrl.initialConvertRate.value,
            allowDecimal: false,
          )
        : '';
    if (_notesCtrl.text != _formCtrl.notes.value) {
      _notesCtrl.text = _formCtrl.notes.value;
    }
  }

  void _switchCurrency(CurrencyCode next) {
    _formCtrl.setCurrency(next);
    if (_formCtrl.amount.value > 0) {
      final formatted = AppFormatters.formatInputNumber(
        _formCtrl.amount.value,
        allowDecimal: next == CurrencyCode.usd,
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
    _amountFocus.dispose();
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _initConvUsdCtrl.dispose();
    _initConvRateCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BuildContext context) async {
    dismissKeyboard();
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
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 112),
          children: [
            Obx(() {
              final settings = settingsCtrl.settings.value;
              final lang = settings.locale.languageCode;
              final dailyRate = settings.dailyRate;
              final type = _formCtrl.type.value;
              final currency = _formCtrl.currency.value;
              final category = _formCtrl.category.value;
              final date = _formCtrl.date.value;
              final showInitConv = _formCtrl.showInitialConvertBox;
              final initConvOn = _formCtrl.initialConvertEnabled.value;
              final initConvSyp = _formCtrl.initialConvertSypPreview;
              final err = _formCtrl.errorMessage.value;
              final submitting = _formCtrl.isSubmitting.value;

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
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: tokens.inputFill,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: tokens.glassBorderSubtle,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _CurrencyMiniPill(
                                        label: 'USD',
                                        selected: currency == CurrencyCode.usd,
                                        activeColor: accent,
                                        onTap: () =>
                                            _switchCurrency(CurrencyCode.usd),
                                      ),
                                      _CurrencyMiniPill(
                                        label: 'SYP',
                                        selected: currency == CurrencyCode.syp,
                                        activeColor: accent,
                                        onTap: () =>
                                            _switchCurrency(CurrencyCode.syp),
                                      ),
                                    ],
                                  ),
                                ),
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
                                  decimal: currency == CurrencyCode.usd,
                                ),
                                inputFormatters: [
                                  ThousandsSeparatorInputFormatter(
                                    allowDecimal: currency == CurrencyCode.usd,
                                  ),
                                ],
                                textInputAction: TextInputAction.done,
                                textAlign: TextAlign.center,
                                onTapOutside: (_) =>
                                    dismissKeyboard(node: _amountFocus),
                                onSubmitted: (_) =>
                                    dismissKeyboard(node: _amountFocus),
                                onChanged: (v) => _formCtrl.amount.value =
                                    AppFormatters.parseFormattedNumber(v) ?? 0,
                                style: TextStyle(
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
                                  hintText: currency == CurrencyCode.usd
                                      ? '0.00'
                                      : '0',
                                  hintStyle: TextStyle(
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
                                onChanged: (v) => _formCtrl.title.value = v,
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

                    // 5. Conditional Immediate USD -> SYP Cash Exchange Card (USD Income only)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: showInitConv
                          ? Container(
                              margin: const EdgeInsets.only(top: 16),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: tokens.incomeBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: tokens.incomeBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => _formCtrl
                                        .toggleInitialConvert(!initConvOn),
                                    child: Row(
                                      children: [
                                        Switch.adaptive(
                                          value: initConvOn,
                                          activeTrackColor: tokens.income,
                                          onChanged:
                                              _formCtrl.toggleInitialConvert,
                                        ),
                                        const SizedBox(width: 8),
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
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        GlassPillButton(
                                          label: '25%',
                                          compact: true,
                                          onTap: () => _formCtrl
                                              .setInitialConvertPercent(0.25),
                                        ),
                                        GlassPillButton(
                                          label: '50%',
                                          compact: true,
                                          onTap: () => _formCtrl
                                              .setInitialConvertPercent(0.50),
                                        ),
                                        GlassPillButton(
                                          label: '100%',
                                          compact: true,
                                          onTap: () => _formCtrl
                                              .setInitialConvertPercent(1.0),
                                        ),
                                        GlassPillButton(
                                          label: l10n.useAppRateChip(
                                            AppFormatters.formatRate(dailyRate),
                                          ),
                                          icon: LucideIcons.arrowLeftRight,
                                          compact: true,
                                          onTap: _formCtrl
                                              .applyAppRateToInitialConvert,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: GlassTextField(
                                            controller: _initConvUsdCtrl,
                                            label:
                                                l10n.initialConvertAmountLabel,
                                            hintText: '0.00',
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            inputFormatters: const [
                                              ThousandsSeparatorInputFormatter(
                                                allowDecimal: true,
                                              ),
                                            ],
                                            textDirection: TextDirection.ltr,
                                            onChanged: (v) => _formCtrl
                                                .initialConvertUsd
                                                .value = AppFormatters
                                                    .parseFormattedNumber(v) ??
                                                0,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: GlassTextField(
                                            controller: _initConvRateCtrl,
                                            label: l10n.initialConvertRateLabel,
                                            hintText: '15,000',
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: false,
                                            ),
                                            inputFormatters: const [
                                              ThousandsSeparatorInputFormatter(
                                                allowDecimal: false,
                                              ),
                                            ],
                                            textDirection: TextDirection.ltr,
                                            onChanged: (v) => _formCtrl
                                                .initialConvertRate
                                                .value = AppFormatters
                                                    .parseFormattedNumber(v) ??
                                                0,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (initConvSyp != null) ...[
                                      const SizedBox(height: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: tokens.primarySoft,
                                          borderRadius:
                                              BorderRadius.circular(11),
                                        ),
                                        child: Text(
                                          l10n.initialConvertSummary(
                                            AppFormatters.formatUsd(
                                              _formCtrl.initialConvertUsd.value,
                                            ),
                                            AppFormatters.formatSyp(
                                              initConvSyp,
                                              languageCode: lang,
                                            ),
                                            AppFormatters.formatUsd(
                                              _formCtrl
                                                  .initialConvertRemainingUsd,
                                            ),
                                          ),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: tokens.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 16),

                    // 6. Notes Input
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
                    SizedBox(
                      height: 54,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              isIncome ? tokens.income : tokens.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: submitting
                            ? null
                            : () async {
                                dismissKeyboard();
                                final ok = await _formCtrl.submit();
                                if (ok && context.mounted) {
                                  showAppToast(context, l10n.toastAdded);
                                }
                              },
                        icon: submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(LucideIcons.check, size: 18),
                        label: Text(
                          isIncome ? l10n.saveIncomeBtn : l10n.saveExpenseBtn,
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
          ],
        ),
      ),
    );
  }
}

class _CurrencyMiniPill extends StatelessWidget {
  const _CurrencyMiniPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : tokens.textMuted,
          ),
        ),
      ),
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
