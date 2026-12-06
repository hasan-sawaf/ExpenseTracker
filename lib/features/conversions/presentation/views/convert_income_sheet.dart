import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/utils/thousands_separator_input_formatter.dart';
import 'package:expense_tracker/core/widgets/app_illustration.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_confirm_dialog.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/keyboard_dismiss_scope.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/conversions/presentation/controllers/conversion_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Spacious Liquid Glass bottom sheet for recording and deleting USD -> SYP cash conversions.
class ConvertIncomeSheet extends StatefulWidget {
  const ConvertIncomeSheet({required this.income, super.key});

  final TransactionEntity income;

  static Future<void> show(
    BuildContext context, {
    required TransactionEntity income,
  }) {
    if (income.remainingUSD <= AppConstants.conversionTolerance) {
      final l10n = AppLocalizations.of(context);
      showAppToast(context, l10n.fullyExchangedNotice);
      return Future<void>.value();
    }
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ConvertIncomeSheet(income: income),
    );
  }

  @override
  State<ConvertIncomeSheet> createState() => _ConvertIncomeSheetState();
}

class _ConvertIncomeSheetState extends State<ConvertIncomeSheet> {
  late final ConversionController _ctrl;
  late final TextEditingController _usdCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _notesCtrl;
  Worker? _syncWorker;

  @override
  void initState() {
    super.initState();
    final settingsCtrl = Get.find<AppSettingsController>();
    _ctrl = ConversionController(
      initialIncome: widget.income,
      appDailyRate: settingsCtrl.dailyRate,
      addIncomeConversion: Get.find<AddIncomeConversionUseCase>(),
      deleteIncomeConversion: Get.find<DeleteIncomeConversionUseCase>(),
    )..onInit();

    _usdCtrl = TextEditingController(
      text: widget.income.remainingUSD > 0
          ? AppFormatters.formatInputNumber(
              widget.income.remainingUSD,
              allowDecimal: true,
            )
          : '',
    );
    // Intentionally empty so the user explicitly enters the exchange rate used
    // (or taps the quick-fill app-rate chip).
    _rateCtrl = TextEditingController();
    _notesCtrl = TextEditingController();

    _syncWorker = ever(_ctrl.fieldSyncNonce, (_) {
      _usdCtrl.text = _ctrl.usdAmount.value > 0
          ? AppFormatters.formatInputNumber(
              _ctrl.usdAmount.value,
              allowDecimal: true,
            )
          : '';
      _rateCtrl.text = _ctrl.exchangeRate.value > 0
          ? AppFormatters.formatInputNumber(
              _ctrl.exchangeRate.value,
              allowDecimal: false,
            )
          : '';
      _notesCtrl.text = _ctrl.notes.value;
    });
  }

  @override
  void dispose() {
    _syncWorker?.dispose();
    _ctrl.onClose();
    _usdCtrl.dispose();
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
            constraints: const BoxConstraints(maxWidth: 500),
            child: GlassCard(
            enableBlur: true,
            blurSigma: 14,
            borderRadius: GlassThemeTokens.modalRadius,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Obx(() {
              final income = _ctrl.income.value;
              final isFullyExchanged = _ctrl.isFullyExchanged;
              final receiveSyp = _ctrl.receiveSypPreview;
              final date = _ctrl.date.value;
              final err = _ctrl.errorMessage.value;
              final submitting = _ctrl.isSubmitting.value;

              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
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
                            l10n.convertModalTitle,
                            style: TextStyle(
                              fontSize: 18,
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
                    const SizedBox(height: 10),

                    // Available Balance Banner
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: tokens.incomeBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tokens.incomeBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${CategoryStyles.displayTitle(income, l10n)} (${AppFormatters.formatUsd(income.amount)})',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                l10n.convertAvailableLabel,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: tokens.textMuted,
                                ),
                              ),
                              LtrNumberText(
                                AppFormatters.formatUsd(income.remainingUSD),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.income,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (isFullyExchanged)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: tokens.incomeBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: tokens.incomeBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: tokens.income.withValues(alpha: 0.16),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                LucideIcons.circleCheck,
                                size: 22,
                                color: tokens.income,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.fullyExchangedBadge,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: tokens.income,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.fullyExchangedNotice,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      // Quick Percentage Pills + Quick-Fill App Rate Chip
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          GlassPillButton(
                            label: '25%',
                            compact: true,
                            onTap: () => _ctrl.setPercentOfRemaining(0.25),
                          ),
                          GlassPillButton(
                            label: '50%',
                            compact: true,
                            onTap: () => _ctrl.setPercentOfRemaining(0.50),
                          ),
                          GlassPillButton(
                            label: l10n.convertAllBtn,
                            compact: true,
                            onTap: () => _ctrl.setPercentOfRemaining(1.0),
                          ),
                          GlassPillButton(
                            label: l10n.useAppRateChip(
                              AppFormatters.formatRate(_ctrl.appDailyRate),
                            ),
                            icon: LucideIcons.arrowLeftRight,
                            compact: true,
                            onTap: _ctrl.useAppDailyRate,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: GlassTextField(
                              controller: _usdCtrl,
                              label: l10n.convertUsdAmountLabel,
                              hintText: '0.00',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: const [
                                ThousandsSeparatorInputFormatter(
                                  allowDecimal: true,
                                ),
                              ],
                              textDirection: TextDirection.ltr,
                              onChanged: (v) => _ctrl.usdAmount.value =
                                  AppFormatters.parseFormattedNumber(v) ?? 0,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GlassTextField(
                              controller: _rateCtrl,
                              label: l10n.convertRateLabel,
                              hintText: '15,000',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: false,
                              ),
                              inputFormatters: const [
                                ThousandsSeparatorInputFormatter(
                                  allowDecimal: false,
                                ),
                              ],
                              textDirection: TextDirection.ltr,
                              onChanged: (v) => _ctrl.exchangeRate.value =
                                  AppFormatters.parseFormattedNumber(v) ?? 0,
                            ),
                          ),
                        ],
                      ),
                      if (receiveSyp != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.primarySoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            l10n.convertReceivePreview(
                              AppFormatters.formatSyp(
                                receiveSyp,
                                languageCode: lang,
                              ),
                            ),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.primary,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.convertDateLabel,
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
                                    height: 52,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.inputFill,
                                      borderRadius: BorderRadius.circular(
                                        GlassThemeTokens.inputRadius,
                                      ),
                                      border: Border.all(
                                        color: tokens.glassBorderSubtle,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            AppFormatters.formatUtcDate(
                                              date,
                                              languageCode: lang,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: tokens.textPrimary,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          LucideIcons.calendar,
                                          size: 16,
                                          color: tokens.hintColor,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GlassTextField(
                              controller: _notesCtrl,
                              label: l10n.convertNotesLabel,
                              hintText: l10n.convertNotesPlaceholder,
                              maxLength: AppConstants.maxConversionNotesLength,
                              onChanged: (v) => _ctrl.notes.value = v,
                            ),
                          ),
                        ],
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
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            err,
                            style: TextStyle(
                              color: tokens.danger,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),

                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: submitting
                              ? null
                              : () async {
                                  dismissKeyboard();
                                  final ok = await _ctrl.recordConversion();
                                  if (ok && context.mounted) {
                                    Navigator.of(context).pop();
                                    showAppToast(context, l10n.toastConverted);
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
                                  l10n.convertSubmitBtn,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],

                    // Recorded Conversions History
                    const Divider(height: 30),
                    Text(
                      l10n.convertHistoryLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (income.conversions.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppIllustration(
                              assetPath: AppAssets.emptyExchanges,
                              size: 92,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.noBreakdownData,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...income.conversions.map((c) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.glassSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tokens.glassBorderSubtle),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    LtrNumberText(
                                      '${AppFormatters.formatUsd(c.usdAmount)} @ '
                                      '${AppFormatters.formatRate(c.exchangeRate)} → '
                                      '${AppFormatters.formatSyp(c.sypAmount, languageCode: lang)}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${AppFormatters.formatUtcDate(c.date, languageCode: lang)}'
                                      '${c.notes.isNotEmpty ? ' · ${c.notes}' : ''}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: l10n.removeConversionAria,
                                onPressed: submitting
                                    ? null
                                    : () async {
                                        final confirmed =
                                            await GlassConfirmDialog.show(
                                          context,
                                          title: l10n.deleteConversionTitle,
                                          message: l10n.deleteConversionMessage,
                                          confirmLabel: l10n.deleteBtn,
                                          icon: LucideIcons.trash2,
                                          isDestructive: true,
                                        );
                                        if (!confirmed) return;
                                        final ok =
                                            await _ctrl.removeConversion(c.id);
                                        if (ok && context.mounted) {
                                          showAppToast(
                                            context,
                                            l10n.toastConversionDeleted,
                                          );
                                        }
                                      },
                                icon: Icon(
                                  LucideIcons.trash2,
                                  size: 16,
                                  color: tokens.danger,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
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
