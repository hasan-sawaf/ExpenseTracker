import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/app_version_footer.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_confirm_dialog.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/google_logo_mark.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/core/widgets/navigation/tab_scroll_coordinator.dart';
import 'package:expense_tracker/features/auth/domain/entities/app_user.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/auth/presentation/utils/auth_error_mapper.dart';
import 'package:expense_tracker/features/profile/presentation/widgets/delete_account_dialog.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/settings/presentation/widgets/exchange_rate_sheet.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Page 4: Clean Profile & Preferences page (Appearance, lag-free Language,
/// Exchange Rate shortcut, and themed Liquid Glass Sign Out confirmation).
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with BranchScrollMixin<ProfilePage> {
  @override
  int get branchIndex => 4;
  // Retains the last signed-in user identity while Sign Out fades cleanly to
  // LoginPage on Android so the avatar/name never flash blank mid-transition.
  AppUser? _lastSignedInUser;

  Future<void> _confirmSignOut(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final signedOutMsg = l10n.authSignedOutToast;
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
      waitForDismissAnimation: true,
      keepBackdropFrozenOnConfirm: true,
    );
    if (!confirmed) return;
    if (!context.mounted) {
      NativeBackdropFreeze.clearImmediately();
      return;
    }

    // Dialog exit animation has fully completed and AppShellView remains frozen
    // as a pure RawImage (0 UiKitViews). Swap straight to LoginPage, then
    // release the frozen snapshot so zero Profile UiKitViews ever thrash.
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await Get.find<AuthController>().signOut();
    } finally {
      NativeBackdropFreeze.clearImmediately();
    }
    if (messenger != null) {
      Future<void>.delayed(const Duration(milliseconds: 120), () {
        if (messenger.mounted) {
          showAppToast(
            messenger.context,
            signedOutMsg,
            messenger: messenger,
          );
        }
      });
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final deletedMsg = l10n.authAccountDeletedToast;
    final auth = Get.find<AuthController>();
    final settingsCtrl = Get.find<AppSettingsController>();

    final confirmed = await DeleteAccountDialog.show(context);
    if (!confirmed) return;
    if (!context.mounted) {
      NativeBackdropFreeze.clearImmediately();
      return;
    }

    final isOnline = settingsCtrl.isOnline.value;
    final isCloudUser = auth.user.value?.isCloudAccount ?? false;
    if (isCloudUser && !isOnline) {
      NativeBackdropFreeze.clearImmediately();
      showAppToast(context, l10n.authErrNetwork, isError: true);
      return;
    }

    if (auth.needsRecentLoginForDelete()) {
      if (auth.isGoogleUser) {
        final ok = await auth.reauthenticateGoogleForDelete();
        if (!ok) {
          NativeBackdropFreeze.clearImmediately();
          final err = auth.errorCode.value;
          if (err != null && context.mounted) {
            showAppToast(
              context,
              AuthErrorMapper.localize(err, l10n),
              isError: true,
            );
          }
          return;
        }
      } else {
        final password =
            await DeleteAccountDialog.showPasswordReauthDialog(context);
        if (password == null || !context.mounted) {
          NativeBackdropFreeze.clearImmediately();
          return;
        }
        final ok = await auth.reauthenticatePasswordForDelete(password);
        if (!ok) {
          NativeBackdropFreeze.clearImmediately();
          if (context.mounted) {
            final err = auth.errorCode.value ?? AuthErrorCode.wrongCredentials;
            showAppToast(
              context,
              AuthErrorMapper.localize(err, l10n),
              isError: true,
            );
          }
          return;
        }
      }
    }

    if (!context.mounted) {
      NativeBackdropFreeze.clearImmediately();
      return;
    }

    final messenger = ScaffoldMessenger.maybeOf(context);
    bool deleted = false;
    try {
      deleted = await auth.deleteAccount(isOnline: isOnline);
    } finally {
      NativeBackdropFreeze.clearImmediately();
    }

    if (deleted) {
      if (messenger != null) {
        Future<void>.delayed(const Duration(milliseconds: 120), () {
          if (messenger.mounted) {
            showAppToast(
              messenger.context,
              deletedMsg,
              messenger: messenger,
            );
          }
        });
      }
    } else if (context.mounted) {
      final err = auth.errorCode.value ?? AuthErrorCode.unknown;
      showAppToast(
        context,
        AuthErrorMapper.localize(err, l10n),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final auth = Get.find<AuthController>();
    final settingsCtrl = Get.find<AppSettingsController>();
    final syncEngine = Get.find<OfflineSyncEngine>();
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Obx(() {
          final liveUser = auth.user.value;
          if (liveUser != null) {
            _lastSignedInUser = liveUser;
          }
          final user = liveUser ?? _lastSignedInUser;
          final displayInitials = user?.initials ?? auth.initials;
          final displayName = user?.effectiveName ?? auth.displayName;
          final displayEmail = user?.email ?? auth.email;
          final settings = settingsCtrl.settings.value;
          final isDark = settings.themeMode == ThemeMode.dark ||
              (settings.themeMode == ThemeMode.system &&
                  platformBrightness == Brightness.dark);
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
            controller: branchScrollController,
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
                            displayInitials,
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
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  if (user?.isGoogleSignIn ?? false)
                                    const GoogleLogoMark(
                                      key: ValueKey('profile_provider_google_icon'),
                                      size: 14.5,
                                    )
                                  else
                                    Icon(
                                      LucideIcons.mail,
                                      key: const ValueKey(
                                        'profile_provider_email_icon',
                                      ),
                                      size: 14.5,
                                      color: tokens.primary,
                                    ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      displayEmail,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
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
                                    AppGlassButton(
                                      label: l10n.syncNowBtn,
                                      icon: LucideIcons.refreshCw,
                                      variant: AppGlassButtonVariant.tinted,
                                      tint: tokens.primary,
                                      height: 30,
                                      expand: false,
                                      fontSize: 11.5,
                                      borderRadius: GlassThemeTokens.pillRadius,
                                      horizontalPadding: 10,
                                      onPressed: () => syncEngine.syncNow(),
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
                    GlassSegmentedControl<bool>(
                      expand: true,
                      selected: isDark,
                      onChanged: (dark) => settingsCtrl.setThemeMode(
                        dark ? ThemeMode.dark : ThemeMode.light,
                      ),
                      segments: [
                        GlassSegment(
                          value: false,
                          label: l10n.authLightMode,
                        ),
                        GlassSegment(
                          value: true,
                          label: l10n.authDarkMode,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    _ProfileSectionHeader(
                      icon: LucideIcons.globe,
                      label: l10n.authLanguageLabel,
                    ),
                    const SizedBox(height: 10),
                    GlassSegmentedControl<bool>(
                      expand: true,
                      directionLocked: true,
                      selected: settings.isArabic,
                      onChanged: (ar) => settingsCtrl.setLocale(
                        ar ? const Locale('ar') : const Locale('en'),
                      ),
                      segments: [
                        GlassSegment(
                          value: false,
                          label: l10n.authLanguageEnglish,
                        ),
                        GlassSegment(
                          value: true,
                          label: l10n.authLanguageArabic,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 4. Sign Out & Permanent Delete Account Actions
              AppGlassButton(
                label: l10n.authSignOutBtn,
                icon: LucideIcons.logOut,
                variant: AppGlassButtonVariant.destructive,
                height: 52,
                onPressed: auth.isBusy.value
                    ? null
                    : () => _confirmSignOut(context),
              ),
              const SizedBox(height: 10),
              AppGlassButton(
                key: const ValueKey('profile_delete_account_btn'),
                label: l10n.authDeleteAccountBtn,
                icon: LucideIcons.trash2,
                sfSymbol: 'trash',
                variant: AppGlassButtonVariant.destructive,
                filledDestructive: true,
                height: 52,
                onPressed: auth.isBusy.value
                    ? null
                    : () => _confirmDeleteAccount(context),
              ),
              const SizedBox(height: 22),
              const AppVersionFooter(),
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
