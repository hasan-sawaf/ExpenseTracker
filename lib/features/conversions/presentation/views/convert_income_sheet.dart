import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/conversions/presentation/controllers/conversion_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Liquid Glass bottom sheet for recording and deleting USD -> SYP cash conversions.
class ConvertIncomeSheet extends StatefulWidget {
  const ConvertIncomeSheet({required this.income, super.key});

  final TransactionEntity income;

  static Future<void> show(
    BuildContext context, {
    required TransactionEntity income,
  }) {
    return showModalBottomSheet<void>(
      context: context,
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
      defaultDailyRate: settingsCtrl.dailyRate,
      addIncomeConversion: Get.find<AddIncomeConversionUseCase>(),
      deleteIncomeConversion: Get.find<DeleteIncomeConversionUseCase>(),
    )..onInit();

    _usdCtrl = TextEditingController(
      text: widget.income.remainingUSD > 0
          ? widget.income.remainingUSD.toString()
          : '',
    );
    _rateCtrl = TextEditingController(
      text: settingsCtrl.dailyRate.round().toString(),
    );
    _notesCtrl = TextEditingController();

    _syncWorker = ever(_ctrl.fieldSyncNonce, (_) {
      _usdCtrl.text =
          _ctrl.usdAmount.value > 0 ? _ctrl.usdAmount.value.toString() : '';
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

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 24, 12, bottomInset + 14),
      child: GlassCard(
        borderRadius: GlassThemeTokens.modalRadius,
        child: Obx(() {
          final income = _ctrl.income.value;
          final receiveSyp = _ctrl.receiveSypPreview;
          final date = _ctrl.date.value;
          final err = _ctrl.errorMessage.value;
          final submitting = _ctrl.isSubmitting.value;

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.convertModalTitle,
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

                // Available Balance Banner
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.incomeBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.incomeBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${income.title} (${AppFormatters.formatUsd(income.amount)})',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.convertAvailableLabel,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: tokens.textMuted,
                            ),
                          ),
                          LtrNumberText(
                            AppFormatters.formatUsd(income.remainingUSD),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: tokens.income,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Quick Percentage Pills
                Wrap(
                  spacing: 6,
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
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _usdCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (v) => _ctrl.usdAmount.value =
                            double.tryParse(v.trim()) ?? 0,
                        decoration: InputDecoration(
                          labelText: l10n.convertUsdAmountLabel,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _rateCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: false,
                        ),
                        onChanged: (v) => _ctrl.exchangeRate.value =
                            double.tryParse(v.trim()) ?? 0,
                        decoration: InputDecoration(
                          labelText: l10n.convertRateLabel,
                        ),
                      ),
                    ),
                  ],
                ),
                if (receiveSyp != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.convertReceivePreview(
                      AppFormatters.formatSyp(receiveSyp, languageCode: lang),
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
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
                            labelText: l10n.convertDateLabel,
                            suffixIcon:
                                const Icon(LucideIcons.calendar, size: 16),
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
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _notesCtrl,
                        maxLength: AppConstants.maxConversionNotesLength,
                        onChanged: (v) => _ctrl.notes.value = v,
                        decoration: InputDecoration(
                          labelText: l10n.convertNotesLabel,
                          hintText: l10n.convertNotesPlaceholder,
                          counterText: '',
                        ),
                      ),
                    ),
                  ],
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
                              final ok = await _ctrl.recordConversion();
                              if (ok && context.mounted) {
                                showAppToast(context, l10n.toastConverted);
                              }
                            },
                      child: Text(l10n.convertSubmitBtn),
                    ),
                  ],
                ),

                // Recorded Conversions History
                const Divider(height: 28),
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
                    child: Text(
                      l10n.noBreakdownData,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                    ),
                  )
                else
                  ...income.conversions.map((c) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.glassSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: tokens.glassBorder),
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
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textPrimary,
                                  ),
                                ),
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
                                    final ok = await _ctrl.removeConversion(c.id);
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
    );
  }
}
