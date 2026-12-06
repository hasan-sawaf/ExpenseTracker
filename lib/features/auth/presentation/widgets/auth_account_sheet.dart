import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Spacious Liquid Glass bottom sheet for Account info, Appearance, Language,
/// Display Currency, and clean Sign Out (zero technical or backend jargon).
class AccountPreferencesSheet extends StatelessWidget {
  const AccountPreferencesSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AccountPreferencesSheet(),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.authSignOutConfirmTitle),
        content: Text(l10n.authSignOutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: tokens.danger,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.authSignOutBtn),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    Navigator.of(context).pop();
    await Get.find<AuthController>().signOut();
    if (!context.mounted) return;
    showAppToast(context, l10n.authSignedOutToast);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final auth = Get.find<AuthController>();
    final settingsController = Get.find<AppSettingsController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: GlassCard(
            enableBlur: true,
            blurSigma: 14,
            borderRadius: GlassThemeTokens.modalRadius,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: SingleChildScrollView(
              child: Obx(() {
                final user = auth.user.value;
                final settings = settingsController.settings.value;
                final isOnline = settingsController.isOnline.value;
                final isCloud = user?.isCloudAccount ?? false;
                final statusColor = isCloud
                    ? (isOnline ? tokens.income : tokens.danger)
                    : tokens.primary;
                final statusText = isCloud
                    ? (isOnline ? l10n.authSyncActive : l10n.apiOffline)
                    : l10n.authLocalPrivateMode;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Drag handle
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
                        Expanded(
                          child: Text(
                            l10n.authAccountTitle,
                            style: TextStyle(
                              fontSize: 19,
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
                    const SizedBox(height: 14),

                    // User Profile Header Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: tokens.glassSoft,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: tokens.glassBorderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      tokens.primary,
                                      tokens.primaryHover,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  auth.initials,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      auth.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      auth.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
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
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(
                                    GlassThemeTokens.pillRadius,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: statusColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      statusText,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: statusColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.authPersonalDataNote,
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Display Currency Section
                    _PreferenceSectionLabel(
                      icon: LucideIcons.coins,
                      label: l10n.authDisplayCurrencyLabel,
                    ),
                    const SizedBox(height: 8),
                    _SegmentedOptionsRow<DisplayCurrencyMode>(
                      selected: settings.displayCurrency,
                      options: [
                        (DisplayCurrencyMode.both, l10n.viewBoth),
                        (DisplayCurrencyMode.usd, l10n.viewUSD),
                        (DisplayCurrencyMode.syp, l10n.sypBtn),
                      ],
                      onSelected: settingsController.setDisplayCurrency,
                    ),

                    const SizedBox(height: 16),

                    // Appearance Section
                    _PreferenceSectionLabel(
                      icon: isDark ? LucideIcons.moon : LucideIcons.sun,
                      label: l10n.authAppearanceLabel,
                    ),
                    const SizedBox(height: 8),
                    _SegmentedOptionsRow<bool>(
                      selected: isDark,
                      options: [
                        (false, l10n.authLightMode),
                        (true, l10n.authDarkMode),
                      ],
                      onSelected: (dark) => settingsController.setThemeMode(
                        dark ? ThemeMode.dark : ThemeMode.light,
                      ),
                    ),

                    const SizedBox(height: 16),

    // Language Section (direction-locked LTR & instant switch so no LTR<->RTL lag)
                    _PreferenceSectionLabel(
                      icon: LucideIcons.globe,
                      label: l10n.authLanguageLabel,
                    ),
                    const SizedBox(height: 8),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: _SegmentedOptionsRow<bool>(
                        selected: settings.isArabic,
                        animate: false,
                        options: [
                          (false, l10n.authLanguageEnglish),
                          (true, l10n.authLanguageArabic),
                        ],
                        onSelected: (ar) => settingsController.setLocale(
                          ar ? const Locale('ar') : const Locale('en'),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Sign Out CTA
                    SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: auth.isBusy.value
                            ? null
                            : () => _confirmSignOut(context),
                        icon: Icon(LucideIcons.logOut, size: 18, color: tokens.danger),
                        label: Text(
                          l10n.authSignOutBtn,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: tokens.danger,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: tokens.dangerBg.withValues(alpha: 0.45),
                          side: BorderSide(
                            color: tokens.danger.withValues(alpha: 0.35),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreferenceSectionLabel extends StatelessWidget {
  const _PreferenceSectionLabel({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Row(
      children: [
        Icon(icon, size: 15, color: tokens.primary),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: tokens.textMuted,
          ),
        ),
      ],
    );
  }
}

class _SegmentedOptionsRow<T> extends StatelessWidget {
  const _SegmentedOptionsRow({
    required this.selected,
    required this.options,
    required this.onSelected,
    this.animate = true,
  });

  final T selected;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.glassSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.glassBorderSubtle),
      ),
      child: Row(
        children: options.map((entry) {
          final isSelected = entry.$1 == selected;
          final label = Text(
            entry.$2,
            softWrap: false,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : tokens.textMuted,
            ),
          );
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelected(entry.$1),
              child: animate
                  ? AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? tokens.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: label,
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? tokens.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: label,
                    ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
