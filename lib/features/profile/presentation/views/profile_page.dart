import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_confirm_dialog.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/settings/presentation/widgets/exchange_rate_sheet.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 4: Clean Profile & Preferences page (Appearance, lag-free Language,
/// Exchange Rate shortcut, and themed Liquid Glass Sign Out confirmation).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _confirmSignOut(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final pendingCount = Get.find<OfflineSyncEngine>().pendingCount.value;
    final message = pendingCount > 0
        ? '${l10n.authSignOutConfirmMessage}\n\n${l10n.authSignOutPendingNote(pendingCount)}'
        : l10n.authSignOutConfirmMessage;

    final confirmed = await GlassConfirmDialog.show(
      context,
      title: l10n.authSignOutConfirmTitle,
      message: message,
      confirmLabel: l10n.authSignOutBtn,
      icon: LucideIcons.logOut,
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await Get.find<AuthController>().signOut();
    if (!context.mounted) return;
    showAppToast(context, l10n.authSignedOutToast);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final auth = Get.find<AuthController>();
    final settingsCtrl = Get.find<AppSettingsController>();
    final syncEngine = Get.find<OfflineSyncEngine>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Obx(() {
          final user = auth.user.value;
          final settings = settingsCtrl.settings.value;
          final isOnline = settingsCtrl.isOnline.value;
          final isCloud = user?.isCloudAccount ?? false;
          final syncStatus = syncEngine.status.value;
          final pending = syncEngine.pendingCount.value;

          final Color statusColor;
          final String statusText;
          if (!isCloud || !syncEngine.isCloudSyncEnabled) {
            statusColor = tokens.primary;
            statusText = l10n.authLocalPrivateMode;
          } else if (!isOnline || syncStatus == SyncStatus.offline) {
            statusColor = tokens.danger;
            statusText = pending > 0
                ? l10n.syncStatusOfflinePending(pending)
                : l10n.syncStatusOffline;
          } else if (syncStatus == SyncStatus.syncing) {
            statusColor = tokens.primary;
            statusText = l10n.syncStatusSyncing;
          } else if (pending > 0 || syncStatus == SyncStatus.error) {
            statusColor = tokens.primary;
            statusText = l10n.syncStatusPending(pending);
          } else {
            statusColor = tokens.income;
            statusText = l10n.syncStatusSynced;
          }

          final showSyncNow = isCloud &&
              syncEngine.isCloudSyncEnabled &&
              isOnline &&
              syncStatus != SyncStatus.syncing &&
              (pending > 0 || syncStatus == SyncStatus.error);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 112),
            children: [
              // 1. User Account Card
              GlassCard(
                padding: const EdgeInsets.all(20),
                borderRadius: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [tokens.primary, tokens.primaryHover],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: tokens.primary.withValues(alpha: 0.25),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Text(
                            auth.initials,
                            style: const TextStyle(
                              fontSize: 20,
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
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                auth.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: tokens.textMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          statusColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(
                                        GlassThemeTokens.pillRadius,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (syncStatus == SyncStatus.syncing)
                                          SizedBox(
                                            width: 10,
                                            height: 10,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 1.8,
                                              color: statusColor,
                                            ),
                                          )
                                        else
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
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: statusColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (showSyncNow)
                                    InkWell(
                                      onTap: () => syncEngine.syncNow(),
                                      borderRadius: BorderRadius.circular(
                                        GlassThemeTokens.pillRadius,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: tokens.primarySoft,
                                          borderRadius: BorderRadius.circular(
                                            GlassThemeTokens.pillRadius,
                                          ),
                                          border: Border.all(
                                            color: tokens.primary
                                                .withValues(alpha: 0.3),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              LucideIcons.refreshCw,
                                              size: 11,
                                              color: tokens.primary,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              l10n.syncNowBtn,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: tokens.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.authPersonalDataNote,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. Quick Exchange Rate Shortcut Card
              InkWell(
                onTap: () => ExchangeRateSheet.show(context),
                borderRadius: BorderRadius.circular(20),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                  borderRadius: 20,
                  child: Row(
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
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.profileQuickRateTitle,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            LtrNumberText(
                              '1 \$ = ${AppFormatters.formatRate(settings.dailyRate)} ${l10n.rateUnitSuffix}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: tokens.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        isRtl
                            ? LucideIcons.chevronLeft
                            : LucideIcons.chevronRight,
                        size: 18,
                        color: tokens.hintColor,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 3. Preferences Card (Appearance + Lag-Free Language only)
              GlassCard(
                padding: const EdgeInsets.all(20),
                borderRadius: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProfileSectionHeader(
                      icon: isDark ? LucideIcons.moon : LucideIcons.sun,
                      label: l10n.authAppearanceLabel,
                    ),
                    const SizedBox(height: 10),
                    _CrispSegmentedControl<bool>(
                      selected: isDark,
                      options: [
                        (false, l10n.authLightMode),
                        (true, l10n.authDarkMode),
                      ],
                      onSelected: (dark) => settingsCtrl.setThemeMode(
                        dark ? ThemeMode.dark : ThemeMode.light,
                      ),
                    ),
                    const SizedBox(height: 20),

                    _ProfileSectionHeader(
                      icon: LucideIcons.globe,
                      label: l10n.authLanguageLabel,
                    ),
                    const SizedBox(height: 10),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: _CrispSegmentedControl<bool>(
                        selected: settings.isArabic,
                        animate: false,
                        options: [
                          (false, l10n.authLanguageEnglish),
                          (true, l10n.authLanguageArabic),
                        ],
                        onSelected: (ar) => settingsCtrl.setLocale(
                          ar ? const Locale('ar') : const Locale('en'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 4. Sign Out Button
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: auth.isBusy.value
                      ? null
                      : () => _confirmSignOut(context),
                  icon: Icon(
                    LucideIcons.logOut,
                    size: 18,
                    color: tokens.danger,
                  ),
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
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _ProfileSectionHeader extends StatelessWidget {
  const _ProfileSectionHeader({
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
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: tokens.textMuted,
          ),
        ),
      ],
    );
  }
}

class _CrispSegmentedControl<T> extends StatelessWidget {
  const _CrispSegmentedControl({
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
        color: tokens.inputFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.glassBorderSubtle),
      ),
      child: Row(
        children: options.map((entry) {
          final isSelected = entry.$1 == selected;
          final child = Text(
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
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 6,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? tokens.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: child,
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 6,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? tokens.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: child,
                    ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
