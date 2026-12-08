import 'dart:async';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/utils/thousands_separator_input_formatter.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_shimmer.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/keyboard_dismiss_scope.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Clean 120 FPS bottom sheet for managing Today's Exchange Rate:
/// - **Top-right native iOS 26/27 Liquid Glass `New | Old` SYP switch** that
///   instantaneously rescales the entire app, exchange inputs, steppers, and
///   live API rates (`150` New SYP ⇔ `15,000` Old SYP).
/// - **Native iOS 26/27 Liquid Glass `Manual | Live API` switch**:
///   - **Manual**: stepper (`±5` New / `±500` Old) + direct input.
///   - **Live API**: fetches real-time USD/SYP rates (Market & Central Bank,
///     Buy / Mid / Sell) from the public LiraScope API with offline caching.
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
  late final AppSettingsController _settingsCtrl;
  late final TextEditingController _rateCtrl;
  late ExchangeRateMode _selectedMode;
  late ExchangeRateFeedSource _selectedFeedSource;
  String? _rateError;

  @override
  void initState() {
    super.initState();
    _settingsCtrl = Get.find<AppSettingsController>();
    final s = _settingsCtrl.settings.value;
    _selectedMode = s.exchangeRateMode;
    _selectedFeedSource = s.liveFeedSource;

    final initialManualCanonical =
        s.manualDailyRate > 0 ? s.manualDailyRate : s.dailyRate;
    _rateCtrl = TextEditingController(
      text: _formatCanonicalForInput(
        initialManualCanonical,
        s.sypDenomination,
      ),
    );

    if (_selectedMode.isLiveApi) {
      unawaited(_settingsCtrl.refreshLiveRate(applyIfActive: true));
    }
  }

  @override
  void dispose() {
    _rateCtrl.dispose();
    super.dispose();
  }

  String _formatCanonicalForInput(
    double canonicalRate,
    SypDenomination unit,
  ) {
    return AppFormatters.formatInputNumber(
      unit.toDisplay(canonicalRate),
      allowDecimal: unit.allowsDecimals,
    );
  }

  /// Switches the entire application's SYP denomination (`New | Old`) and
  /// rescales the visible manual input value in place with zero precision loss.
  Future<void> _onSypDenominationChanged(SypDenomination nextUnit) async {
    final prevUnit = _settingsCtrl.sypDenomination;
    if (prevUnit == nextUnit) return;

    dismissKeyboard();
    HapticFeedback.selectionClick();

    // Preserve whatever the user had typed by converting prevUnit -> canonical -> nextUnit.
    final parsedPrev = AppFormatters.parseFormattedNumber(_rateCtrl.text);
    final canonical = (parsedPrev != null && parsedPrev > 0)
        ? prevUnit.toCanonical(parsedPrev)
        : _settingsCtrl.manualDailyRate;

    await _settingsCtrl.setSypDenomination(nextUnit);

    if (!mounted) return;
    final formatted = _formatCanonicalForInput(canonical, nextUnit);
    _rateCtrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() => _rateError = null);
  }

  void _onModeChanged(ExchangeRateMode nextMode) {
    if (_selectedMode == nextMode) return;
    dismissKeyboard();
    HapticFeedback.selectionClick();
    setState(() {
      _selectedMode = nextMode;
      _rateError = null;
    });
    if (nextMode.isLiveApi) {
      unawaited(
        _settingsCtrl.refreshLiveRate(
          forceRefresh: _settingsCtrl.cachedLiveRate == null,
          applyIfActive: _settingsCtrl.isLiveApiMode,
          feedSource: _selectedFeedSource,
        ),
      );
    }
  }

  void _onFeedSourceChanged(ExchangeRateFeedSource nextSource) {
    if (_selectedFeedSource == nextSource) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedFeedSource = nextSource);
    if (_settingsCtrl.isLiveApiMode) {
      unawaited(_settingsCtrl.setLiveFeedSource(nextSource));
    }
  }

  void _stepManual(double displayDelta, SypDenomination unit) {
    dismissKeyboard();
    HapticFeedback.selectionClick();
    final parsed = AppFormatters.parseFormattedNumber(_rateCtrl.text) ??
        unit.toDisplay(_settingsCtrl.manualDailyRate);
    final nextDisplay = (parsed + displayDelta).clamp(
      unit.minStepperRate,
      unit.isNew ? 1e9 : 1e11,
    );
    final formatted = AppFormatters.formatInputNumber(
      nextDisplay,
      allowDecimal: unit.allowsDecimals,
    );
    _rateCtrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() => _rateError = null);
  }

  Future<void> _saveManual() async {
    dismissKeyboard();
    final l10n = AppLocalizations.of(context);
    final unit = _settingsCtrl.sypDenomination;
    final parsed = AppFormatters.parseFormattedNumber(_rateCtrl.text);
    if (parsed == null || parsed <= 0) {
      setState(() => _rateError = l10n.validationClientRate);
      return;
    }
    final canonical = unit.toCanonical(parsed);
    if (canonical <= 0) {
      setState(() => _rateError = l10n.validationClientRate);
      return;
    }
    await _settingsCtrl.setDailyRate(canonical);
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppToast(context, l10n.toastRateUpdated);
  }

  Future<void> _applyLiveRate() async {
    dismissKeyboard();
    final l10n = AppLocalizations.of(context);
    var live = _settingsCtrl.cachedLiveRate;
    live ??= await _settingsCtrl.refreshLiveRate(
      forceRefresh: true,
      forceApply: true,
      feedSource: _selectedFeedSource,
    );
    if (live == null) return;

    await _settingsCtrl.setExchangeRateMode(
      ExchangeRateMode.liveApi,
      feedSource: _selectedFeedSource,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppToast(context, l10n.toastLiveRateActivated);
  }

  String _formatUpdatedTimestamp(DateTime utcTime, String langCode) {
    final local = utcTime.toLocal();
    final now = DateTime.now();
    final isToday = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    final pattern = isToday ? 'HH:mm' : 'MMM d, HH:mm';
    return DateFormat(pattern, langCode == 'ar' ? 'ar' : 'en_US').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inputBackdrop =
        isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F5F9);
    final heroCardBg = isDark
        ? tokens.primary.withValues(alpha: 0.14)
        : tokens.primary.withValues(alpha: 0.08);
    final heroCardBorder =
        tokens.primary.withValues(alpha: isDark ? 0.30 : 0.18);

    return GlassSheetSurface(
      maxWidth: 480,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
      child: Obx(() {
        final settings = _settingsCtrl.settings.value;
        final unit = settings.sypDenomination;
        final lang = settings.locale.languageCode;
        final isFetching = _settingsCtrl.isFetchingLiveRate.value;
        final errorCode = _settingsCtrl.liveRateErrorCode.value;
        final isOnline = _settingsCtrl.isOnline.value;
        final liveEntity = settings.cachedLiveRate;

        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Row with Top-Right Native iOS 26/27 Liquid Glass New | Old SYP Switch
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
                      size: 17,
                      color: tokens.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.todayRateLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassSegmentedControl<SypDenomination>(
                    key: const ValueKey('syp_denomination_switch'),
                    selected: unit,
                    onChanged: _onSypDenominationChanged,
                    compact: true,
                    width: 112,
                    selectedColor: tokens.primary,
                    segments: [
                      GlassSegment(
                        value: SypDenomination.newSyp,
                        label: l10n.sypUnitNew,
                      ),
                      GlassSegment(
                        value: SypDenomination.oldSyp,
                        label: l10n.sypUnitOld,
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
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
              const SizedBox(height: 16),

              // Primary Mode Switch: Manual | Live API (Native iOS 26/27 Liquid Glass)
              GlassSegmentedControl<ExchangeRateMode>(
                key: const ValueKey('exchange_rate_mode_switch'),
                selected: _selectedMode,
                onChanged: _onModeChanged,
                expand: true,
                selectedColor: tokens.primary,
                segments: [
                  GlassSegment(
                    value: ExchangeRateMode.manual,
                    label: l10n.rateModeManual,
                  ),
                  GlassSegment(
                    value: ExchangeRateMode.liveApi,
                    label: l10n.rateModeLiveApi,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_selectedMode == ExchangeRateMode.manual)
                _buildManualSection(
                  tokens: tokens,
                  l10n: l10n,
                  unit: unit,
                  heroCardBg: heroCardBg,
                  heroCardBorder: heroCardBorder,
                  inputBackdrop: inputBackdrop,
                )
              else
                _buildLiveApiSection(
                  tokens: tokens,
                  l10n: l10n,
                  unit: unit,
                  lang: lang,
                  isDark: isDark,
                  heroCardBg: heroCardBg,
                  heroCardBorder: heroCardBorder,
                  inputBackdrop: inputBackdrop,
                  liveEntity: liveEntity,
                  isFetching: isFetching,
                  errorCode: errorCode,
                  isOnline: isOnline,
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildManualSection({
    required GlassThemeTokens tokens,
    required AppLocalizations l10n,
    required SypDenomination unit,
    required Color heroCardBg,
    required Color heroCardBorder,
    required Color inputBackdrop,
  }) {
    final step = unit.rateStepperStep;
    final stepText = AppFormatters.formatInputNumber(step, allowDecimal: false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live Prominent Manual Rate Preview Card
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _rateCtrl,
          builder: (context, value, _) {
            final parsed = AppFormatters.parseFormattedNumber(value.text);
            final effectiveCanonical = (parsed != null && parsed > 0)
                ? unit.toCanonical(parsed)
                : _settingsCtrl.manualDailyRate;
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
                    l10n.exchangeRateHelper,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: LtrNumberText(
                      '1 \$ = ${AppFormatters.formatRate(effectiveCanonical, sypDenomination: unit)} ${l10n.rateUnitSuffix}',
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

        // Responsive Native iOS Liquid Glass Stepper (-500/+500 Old or -5/+5 New) + Input
        LayoutBuilder(
          builder: (context, constraints) {
            final isTight = constraints.maxWidth < 350;
            final gap = isTight ? 8.0 : 10.0;
            final stepFontSize = isTight ? 13.0 : 14.0;
            final stepPad = isTight ? 10.0 : 14.0;
            final pillWidth = _computeResponsiveStepperWidth(
              context: context,
              labels: ['-$stepText', '+$stepText'],
              fontSize: stepFontSize,
              horizontalPadding: stepPad,
              availableRowWidth: constraints.maxWidth,
              gap: gap,
            );

            Widget buildStepperButton({
              required Key buttonKey,
              required String ariaLabel,
              required String text,
              required VoidCallback onPressed,
            }) {
              return Semantics(
                label: ariaLabel,
                button: true,
                child: SizedBox(
                  width: pillWidth,
                  height: 54,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppGlassButton(
                      key: buttonKey,
                      label: text,
                      variant: AppGlassButtonVariant.glass,
                      tint: tokens.primary,
                      height: 54,
                      expand: true,
                      fontSize: stepFontSize,
                      horizontalPadding: stepPad,
                      onPressed: onPressed,
                    ),
                  ),
                ),
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildStepperButton(
                  buttonKey: const ValueKey('rate_step_decrease_btn'),
                  ariaLabel: l10n.decreaseRateAria,
                  text: '-$stepText',
                  onPressed: () => _stepManual(-step, unit),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: GlassTextField(
                    controller: _rateCtrl,
                    hintText: unit.rateHint,
                    errorText: _rateError,
                    fillColor: inputBackdrop,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: unit.allowsDecimals,
                    ),
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: isTight ? 8 : 12,
                      vertical: 13,
                    ),
                    inputFormatters: [
                      ThousandsSeparatorInputFormatter(
                        allowDecimal: unit.allowsDecimals,
                      ),
                    ],
                    style: TextStyle(
                      fontSize: isTight ? 19 : 21,
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    onChanged: (_) => setState(() => _rateError = null),
                    onSubmitted: (_) => _saveManual(),
                  ),
                ),
                SizedBox(width: gap),
                buildStepperButton(
                  buttonKey: const ValueKey('rate_step_increase_btn'),
                  ariaLabel: l10n.increaseRateAria,
                  text: '+$stepText',
                  onPressed: () => _stepManual(step, unit),
                ),
              ],
            );
          },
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
          onPressed: _saveManual,
        ),
      ],
    );
  }

  Widget _buildLiveApiSection({
    required GlassThemeTokens tokens,
    required AppLocalizations l10n,
    required SypDenomination unit,
    required String lang,
    required bool isDark,
    required Color heroCardBg,
    required Color heroCardBorder,
    required Color inputBackdrop,
    required LiveExchangeRateEntity? liveEntity,
    required bool isFetching,
    required String? errorCode,
    required bool isOnline,
  }) {
    final quote = liveEntity?.quoteFor(_selectedFeedSource);
    final hasCbs = liveEntity?.centralBank != null;
    final statusAmber =
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

    String? errorMessage;
    if (errorCode == 'rate_limited') {
      errorMessage = l10n.liveRateLimitError;
    } else if (errorCode != null) {
      errorMessage = l10n.liveRateFetchError;
    } else if (!isOnline && liveEntity != null) {
      errorMessage = l10n.liveRateOfflineCachedHint;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Feed Source Switch: Market | Central Bank
        if (hasCbs || liveEntity == null) ...[
          GlassSegmentedControl<ExchangeRateFeedSource>(
            key: const ValueKey('live_rate_source_switch'),
            selected: _selectedFeedSource,
            onChanged: _onFeedSourceChanged,
            expand: true,
            compact: true,
            selectedColor: tokens.income,
            segments: [
              GlassSegment(
                value: ExchangeRateFeedSource.market,
                label: l10n.rateSourceMarket,
              ),
              GlassSegment(
                value: ExchangeRateFeedSource.centralBank,
                label: l10n.rateSourceCentralBank,
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],

        // Live Rate Hero Card
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            color: heroCardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: heroCardBorder),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFetching
                          ? tokens.primary
                          : (isOnline && errorCode == null
                              ? tokens.income
                              : statusAmber),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      isFetching
                          ? l10n.liveRateLoadingLabel
                          : (quote != null
                              ? l10n.liveRateUpdatedLabel(
                                  _formatUpdatedTimestamp(
                                    quote.timestampUtc,
                                    lang,
                                  ),
                                )
                              : l10n.rateModeLiveApi),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (isFetching)
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: tokens.primary,
                          ),
                        ),
                      ),
                    )
                  else
                    AppGlassIconButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        unawaited(
                          _settingsCtrl.refreshLiveRate(
                            forceRefresh: true,
                            applyIfActive: _settingsCtrl.isLiveApiMode,
                            feedSource: _selectedFeedSource,
                          ),
                        );
                      },
                      icon: LucideIcons.refreshCw,
                      sfSymbol: 'arrow.clockwise',
                      tooltip: l10n.refreshRateTooltip,
                      tint: tokens.primary,
                      size: 34,
                      iconSize: 15,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (quote == null && isFetching)
                const GlassShimmer(
                  child: ShimmerBox(width: 196, height: 34, borderRadius: 10),
                )
              else if (quote != null)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: LtrNumberText(
                    '1 \$ = ${AppFormatters.formatRate(quote.midCanonical, sypDenomination: unit)} ${l10n.rateUnitSuffix}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      color: tokens.textPrimary,
                    ),
                  ),
                )
              else
                LtrNumberText(
                  '1 \$ = ${AppFormatters.formatRate(AppConstants.defaultExchangeRate, sypDenomination: unit)} ${l10n.rateUnitSuffix}',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: tokens.textMuted,
                  ),
                ),
            ],
          ),
        ),

        // 3-Column Buy / Mid / Sell Breakdown Strip
        if (quote != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuoteStatTile(
                  label: l10n.rateBuyLabel,
                  value: AppFormatters.formatRate(
                    quote.buyCanonical,
                    sypDenomination: unit,
                  ),
                  bgColor: inputBackdrop,
                  accent: tokens.income,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuoteStatTile(
                  label: l10n.rateMidLabel,
                  value: AppFormatters.formatRate(
                    quote.midCanonical,
                    sypDenomination: unit,
                  ),
                  bgColor: inputBackdrop,
                  accent: tokens.primary,
                  highlighted: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuoteStatTile(
                  label: l10n.rateSellLabel,
                  value: AppFormatters.formatRate(
                    quote.sellCanonical,
                    sypDenomination: unit,
                  ),
                  bgColor: inputBackdrop,
                  accent: tokens.expense,
                ),
              ),
            ],
          ),
        ],

        // Graceful Offline / Error Banner with One-Tap Retry
        if (errorMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: (errorCode != null ? tokens.danger : statusAmber)
                  .withValues(alpha: isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (errorCode != null ? tokens.danger : statusAmber)
                    .withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  errorCode != null
                      ? LucideIcons.circleAlert
                      : LucideIcons.wifiOff,
                  size: 16,
                  color: errorCode != null ? tokens.danger : statusAmber,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    errorMessage,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                if (errorCode != null) ...[
                  const SizedBox(width: 8),
                  GlassPillButton(
                    label: l10n.retryBtn,
                    compact: true,
                    tintColor: tokens.primary,
                    onTap: () => _settingsCtrl.refreshLiveRate(
                      forceRefresh: true,
                      applyIfActive: _settingsCtrl.isLiveApiMode,
                      feedSource: _selectedFeedSource,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),

        // Apply Live Rate Button
        AppGlassButton(
          label: l10n.applyLiveRateBtn,
          icon: LucideIcons.check,
          variant: AppGlassButtonVariant.prominent,
          tint: tokens.primary,
          height: 52,
          fontSize: 15.5,
          borderRadius: 15,
          isLoading: isFetching && quote == null,
          onPressed: quote != null || !isFetching ? _applyLiveRate : null,
        ),
      ],
    );
  }

  double _computeResponsiveStepperWidth({
    required BuildContext context,
    required List<String> labels,
    required double fontSize,
    required double horizontalPadding,
    required double availableRowWidth,
    required double gap,
  }) {
    final textScaler = MediaQuery.textScalerOf(context);
    var maxTextWidth = 0.0;
    for (final text in labels) {
      for (final family in const [
        AppTheme.latinFontFamily,
        AppTheme.arabicFontFamily,
      ]) {
        final painter = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontFamily: family,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
            ),
          ),
          maxLines: 1,
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
        )..layout();
        if (painter.width > maxTextWidth) {
          maxTextWidth = painter.width;
        }
      }
    }

    // Reserve full iOS 26 .glass() capsule padding + optical margin so `-500` /
    // `+500` never ellipsize while keeping at least 104px for the center input.
    final desiredWidth = maxTextWidth + (horizontalPadding * 2) + 22.0;
    final maxAllowedWidth = ((availableRowWidth - (gap * 2) - 104.0) / 2.0)
        .clamp(64.0, 140.0);
    return desiredWidth.clamp(68.0, maxAllowedWidth).ceilToDouble();
  }
}

class _QuoteStatTile extends StatelessWidget {
  const _QuoteStatTile({
    required this.label,
    required this.value,
    required this.bgColor,
    required this.accent,
    this.highlighted = false,
  });

  final String label;
  final String value;
  final Color bgColor;
  final Color accent;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: highlighted ? accent.withValues(alpha: 0.11) : bgColor,
        borderRadius: BorderRadius.circular(14),
        border: highlighted
            ? Border.all(color: accent.withValues(alpha: 0.30))
            : null,
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: highlighted ? accent : tokens.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: LtrNumberText(
              value,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
