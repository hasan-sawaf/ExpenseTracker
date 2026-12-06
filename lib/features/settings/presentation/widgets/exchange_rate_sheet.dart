import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/utils/thousands_separator_input_formatter.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/keyboard_dismiss_scope.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Clean bottom sheet for adjusting Today's Exchange Rate (+/- 500 or direct input).
class ExchangeRateSheet extends StatefulWidget {
  const ExchangeRateSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ExchangeRateSheet(),
    );
  }

  @override
  State<ExchangeRateSheet> createState() => _ExchangeRateSheetState();
}

class _ExchangeRateSheetState extends State<ExchangeRateSheet> {
  late final TextEditingController _rateCtrl;
  String? _rateError;

  @override
  void initState() {
    super.initState();
    final current = Get.find<AppSettingsController>().dailyRate;
    _rateCtrl = TextEditingController(
      text: AppFormatters.formatInputNumber(current, allowDecimal: false),
    );
  }

  @override
  void dispose() {
    _rateCtrl.dispose();
    super.dispose();
  }

  void _step(double delta) {
    dismissKeyboard();
    final parsed = AppFormatters.parseFormattedNumber(_rateCtrl.text) ??
        Get.find<AppSettingsController>().dailyRate;
    final next = (parsed + delta).clamp(AppConstants.minStepperRate, 1e11);
    final formatted = AppFormatters.formatInputNumber(next, allowDecimal: false);
    _rateCtrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() => _rateError = null);
  }

  Future<void> _save() async {
    dismissKeyboard();
    final l10n = AppLocalizations.of(context);
    final parsed = AppFormatters.parseFormattedNumber(_rateCtrl.text);
    if (parsed == null || parsed <= 0) {
      setState(() => _rateError = l10n.validationClientRate);
      return;
    }
    await Get.find<AppSettingsController>().setDailyRate(parsed);
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppToast(context, l10n.toastRateUpdated);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final settingsCtrl = Get.find<AppSettingsController>();
    final previewVal = AppFormatters.parseFormattedNumber(_rateCtrl.text) ??
        settingsCtrl.dailyRate;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: GlassCard(
              enableBlur: true,
              blurSigma: 14,
              borderRadius: GlassThemeTokens.modalRadius,
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              child: SingleChildScrollView(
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
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: tokens.hintColor.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: tokens.primarySoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            LucideIcons.arrowLeftRight,
                            size: 18,
                            color: tokens.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.todayRateLabel,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Text(
                                l10n.exchangeRateHelper,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(LucideIcons.x, color: tokens.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _RateStepButton(
                          icon: LucideIcons.minus,
                          label: '-500',
                          tooltip: l10n.decreaseRateAria,
                          onTap: () => _step(-AppConstants.exchangeRateStep),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GlassTextField(
                            controller: _rateCtrl,
                            hintText: '15,000',
                            errorText: _rateError,
                            keyboardType: TextInputType.number,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            inputFormatters: const [
                              ThousandsSeparatorInputFormatter(
                                allowDecimal: false,
                              ),
                            ],
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                            onChanged: (_) => setState(() => _rateError = null),
                            onSubmitted: (_) => _save(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _RateStepButton(
                          icon: LucideIcons.plus,
                          label: '+500',
                          tooltip: l10n.increaseRateAria,
                          onTap: () => _step(AppConstants.exchangeRateStep),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: LtrNumberText(
                        '1 \$ = ${AppFormatters.formatRate(previewVal > 0 ? previewVal : settingsCtrl.dailyRate)} ${l10n.rateUnitSuffix}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Text(
                          l10n.saveRateBtn,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RateStepButton extends StatelessWidget {
  const _RateStepButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 60,
          height: 54,
          decoration: BoxDecoration(
            color: tokens.glassSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tokens.glassBorderSubtle),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: tokens.primary),
              const SizedBox(height: 2),
              LtrNumberText(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
