import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/utils/thousands_separator_input_formatter.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/keyboard_dismiss_scope.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Clean 120 FPS bottom sheet for adjusting Today's Exchange Rate (+/- 500 or direct input).
class ExchangeRateSheet extends StatefulWidget {
  const ExchangeRateSheet({super.key});

  static Future<void> show(BuildContext context) {
    return NativeBackdropFreeze.runWithFrozenBackdrop<void>(
      context,
      () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const ExchangeRateSheet(),
      ),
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
    HapticFeedback.selectionClick();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsCtrl = Get.find<AppSettingsController>();
    final inputBackdrop =
        isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F5F9);
    final heroCardBg = isDark
        ? tokens.primary.withValues(alpha: 0.14)
        : tokens.primary.withValues(alpha: 0.08);
    final heroCardBorder =
        tokens.primary.withValues(alpha: isDark ? 0.30 : 0.18);

    return GlassSheetSurface(
      maxWidth: 460,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Row
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tokens.primarySoft,
                    borderRadius: BorderRadius.circular(13),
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
                          letterSpacing: -0.2,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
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
            const SizedBox(height: 18),

            // Live Prominent Today's Rate Display Card (always unmistakably visible)
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _rateCtrl,
              builder: (context, value, _) {
                final parsed = AppFormatters.parseFormattedNumber(value.text);
                final effectiveRate =
                    (parsed != null && parsed > 0) ? parsed : settingsCtrl.dailyRate;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: heroCardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: heroCardBorder),
                  ),
                  child: Column(
                    children: [
                      Text(
                        l10n.todayRateLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: tokens.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: LtrNumberText(
                          '1 \$ = ${AppFormatters.formatRate(effectiveRate)} ${l10n.rateUnitSuffix}',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Native iOS Liquid Glass Stepper (-500 / +500) + High-Contrast Rate Input
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: l10n.decreaseRateAria,
                  button: true,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppGlassButton(
                      label: '-500',
                      variant: AppGlassButtonVariant.glass,
                      tint: tokens.primary,
                      height: 54,
                      expand: false,
                      fontSize: 14,
                      horizontalPadding: 14,
                      onPressed: () => _step(-AppConstants.exchangeRateStep),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassTextField(
                    controller: _rateCtrl,
                    hintText: '15,000',
                    errorText: _rateError,
                    fillColor: inputBackdrop,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 13,
                    ),
                    inputFormatters: const [
                      ThousandsSeparatorInputFormatter(
                        allowDecimal: false,
                      ),
                    ],
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    onChanged: (_) => setState(() => _rateError = null),
                    onSubmitted: (_) => _save(),
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  label: l10n.increaseRateAria,
                  button: true,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppGlassButton(
                      label: '+500',
                      variant: AppGlassButtonVariant.glass,
                      tint: tokens.primary,
                      height: 54,
                      expand: false,
                      fontSize: 14,
                      horizontalPadding: 14,
                      onPressed: () => _step(AppConstants.exchangeRateStep),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            AppGlassButton(
              label: l10n.saveRateBtn,
              icon: LucideIcons.check,
              variant: AppGlassButtonVariant.prominent,
              tint: tokens.primary,
              height: 52,
              fontSize: 15.5,
              borderRadius: 15,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
