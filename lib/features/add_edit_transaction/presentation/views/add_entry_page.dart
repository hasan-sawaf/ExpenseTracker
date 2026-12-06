import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/widgets/transaction_detail_sheet.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 2: Effortless Add Entry flow with Hero Amount Card, inline currency pill,
/// expandable exchange-rate editor, 1-tap visual category icon grid, animated
/// GlassTextField inputs, quick date pills, and Recent Entries preview.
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
  bool _showRateEditor = false;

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
    final amtStr =
        _formCtrl.amount.value > 0 ? _formCtrl.amount.value.toString() : '';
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

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final settingsCtrl = Get.find<AppSettingsController>();
    final txCtrl = Get.find<TransactionsController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoCols =
            constraints.maxWidth >= AppConstants.tabletGridBreakpoint;

        final formCard = Obx(() {
          final lang = settingsCtrl.languageCode;
          final type = _formCtrl.type.value;
          final currency = _formCtrl.currency.value;
          final category = _formCtrl.category.value;
          final date = _formCtrl.date.value;
          final rate = _formCtrl.exchangeRate.value;
          final showInitConv = _formCtrl.showInitialConvertBox;
          final initConvOn = _formCtrl.initialConvertEnabled.value;
          final eqVal = _formCtrl.equivalentPreviewValue;
          final initConvSyp = _formCtrl.initialConvertSypPreview;
          final err = _formCtrl.errorMessage.value;
          final submitting = _formCtrl.isSubmitting.value;
          final categories = TransactionCategory.forType(type);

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
                  onChanged: _formCtrl.setType,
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
                          Container(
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
                                      _formCtrl.setCurrency(CurrencyCode.usd),
                                ),
                                _CurrencyMiniPill(
                                  label: 'SYP',
                                  selected: currency == CurrencyCode.syp,
                                  activeColor: accent,
                                  onTap: () =>
                                      _formCtrl.setCurrency(CurrencyCode.syp),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: TextField(
                          controller: _amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          textAlign: TextAlign.center,
                          onChanged: (v) => _formCtrl.amount.value =
                              double.tryParse(v.trim()) ?? 0,
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            color: accent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          cursorColor: accent,
                          decoration: InputDecoration(
                            hintText: currency == CurrencyCode.usd ? '0.00' : '0',
                            hintStyle: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: tokens.hintColor.withValues(alpha: 0.7),
                            ),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Tappable Equivalent + Exchange Rate Pill
                      InkWell(
                        onTap: () =>
                            setState(() => _showRateEditor = !_showRateEditor),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.inputFill,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: tokens.glassBorderSubtle),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (eqVal != null) ...[
                                LtrNumberText(
                                  '≈ ${currency == CurrencyCode.syp ? AppFormatters.formatUsd(eqVal) : AppFormatters.formatSyp(eqVal, languageCode: lang)}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.primary,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Text(
                                    '·',
                                    style: TextStyle(color: tokens.hintColor),
                                  ),
                                ),
                              ],
                              LtrNumberText(
                                '1\$ = ${AppFormatters.formatRate(rate > 0 ? rate : settingsCtrl.dailyRate)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textMuted,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Icon(
                                _showRateEditor
                                    ? LucideIcons.chevronUp
                                    : LucideIcons.pencil,
                                size: 12,
                                color: tokens.primary,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Smoothly Expandable Exchange Rate Editor
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: _showRateEditor
                            ? Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: GlassTextField(
                                  controller: _rateCtrl,
                                  label: l10n.exchangeRateLabel,
                                  hintText: '15000',
                                  prefixIcon: LucideIcons.arrowLeftRight,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: false,
                                  ),
                                  textDirection: TextDirection.ltr,
                                  onChanged: (v) => _formCtrl.exchangeRate
                                      .value = double.tryParse(v.trim()) ?? 0,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
                // 3. Title Input — Required for Expenses only (Incomes use Category)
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
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 18),

                // 4. 1-Tap Visual Category Icon Grid
                Text(
                  l10n.categoryLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.textMuted,
                  ),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((cat) {
                    final selected = cat == category;
                    final style = CategoryStyles.of(cat);
                    return GestureDetector(
                      onTap: () => _formCtrl.category.value = cat,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? style.color.withValues(alpha: 0.18)
                              : tokens.inputFill,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? style.color
                                : tokens.glassBorderSubtle,
                            width: selected ? 1.6 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              style.icon,
                              size: 15,
                              color: selected ? style.color : tokens.textMuted,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              CategoryStyles.localizedLabel(cat, l10n),
                              style: TextStyle(
                                fontSize: 13,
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
                const SizedBox(height: 18),

                // 5. Quick Date Pill Wrap — Responsive sizing so "Yesterday" never truncates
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
                      onTap: () => _formCtrl.setQuickDate(yesterday: false),
                    ),
                    _DateQuickPill(
                      label: l10n.yesterdayBtn,
                      selected: isYesterday,
                      onTap: () => _formCtrl.setQuickDate(yesterday: true),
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

                // 6. Smoothly Animated Immediate USD -> SYP Conversion Card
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
                                      onChanged: _formCtrl.toggleInitialConvert,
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
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: GlassTextField(
                                        controller: _initConvUsdCtrl,
                                        label: l10n.initialConvertAmountLabel,
                                        hintText: '0.00',
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        textDirection: TextDirection.ltr,
                                        onChanged: (v) => _formCtrl
                                            .initialConvertUsd
                                            .value = double.tryParse(v.trim()) ??
                                                0,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: GlassTextField(
                                        controller: _initConvRateCtrl,
                                        label: l10n.initialConvertRateLabel,
                                        hintText: '15000',
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: false),
                                        textDirection: TextDirection.ltr,
                                        onChanged: (v) => _formCtrl
                                            .initialConvertRate
                                            .value = double.tryParse(v.trim()) ??
                                                0,
                                      ),
                                    ),
                                  ],
                                ),
                                if (initConvSyp != null) ...[
                                  const SizedBox(height: 10),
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
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.primary,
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

                // 7. Notes Input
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

                // 8. Full-Width 54px Primary Submit Button
                SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: isIncome ? tokens.income : tokens.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: submitting
                        ? null
                        : () async {
                            final ok = await _formCtrl.submit();
                            if (ok && context.mounted) {
                              FocusScope.of(context).unfocus();
                              setState(() => _showRateEditor = false);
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
        });

        final recentCard = Obx(() {
          final lang = settingsCtrl.languageCode;
          final recent = txCtrl.recentEntries;
          final isRtl = Directionality.of(context) == TextDirection.rtl;

          return GlassCard(
            padding: const EdgeInsets.all(18),
            borderRadius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.recentAdditionsTitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => context.go(AppRoutes.transactions),
                      icon: Text(
                        l10n.viewAllTransactionsBtn,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      label: Icon(
                        isRtl
                            ? LucideIcons.chevronLeft
                            : LucideIcons.chevronRight,
                        size: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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

                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => TransactionDetailSheet.show(
                        context,
                        transaction: item,
                      ),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.glassSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: tokens.glassBorderSubtle),
                        ),
                        child: Row(
                          children: [
                            CategoryIconBadge(
                              category: item.category,
                              size: 38,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    CategoryStyles.displayTitle(item, l10n),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.isIncome
                                        ? AppFormatters.formatUtcDate(
                                            item.date,
                                            languageCode: lang,
                                          )
                                        : '${CategoryStyles.localizedLabel(item.category, l10n)} · '
                                            '${AppFormatters.formatUtcDate(item.date, languageCode: lang)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: item.isIncome
                                    ? tokens.income
                                    : tokens.expense,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        });

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
              children: twoCols
                  ? [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 540, child: formCard),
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
