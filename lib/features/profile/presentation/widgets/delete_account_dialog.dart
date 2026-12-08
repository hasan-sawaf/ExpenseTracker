import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Liquid Glass permanent account deletion dialog requiring exact uppercase
/// `'DELETE'` input before enabling the confirmation CTA.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});

  /// Shows the `'DELETE'` confirmation dialog while holding the frozen native
  /// backdrop on iOS 26/27 (`keepBackdropFrozenOnConfirm: true` + `waitForDismissAnimation`).
  static Future<bool> show(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barrierLabel =
        MaterialLocalizations.of(context).modalBarrierDismissLabel;
    final navigator = Navigator.of(context, rootNavigator: true);
    final capturedThemes = InheritedTheme.capture(
      from: context,
      to: navigator.context,
    );

    final result = await NativeBackdropFreeze.runWithFrozenBackdrop<bool>(
      context,
      () async {
        final route = RawDialogRoute<bool>(
          barrierDismissible: true,
          barrierLabel: barrierLabel,
          barrierColor: Colors.black.withValues(alpha: isDark ? 0.64 : 0.38),
          transitionDuration: const Duration(milliseconds: 210),
          pageBuilder: (dialogCtx, _, _) {
            return capturedThemes.wrap(
              const _DialogKeyboardLift(child: DeleteAccountDialog()),
            );
          },
          transitionBuilder: (ctx, animation, _, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved),
                child: child,
              ),
            );
          },
        );
        final popped = await navigator.push<bool>(route);
        await route.completed;
        return popped;
      },
      keepFrozenIf: (confirmed) => confirmed == true,
    );

    return result ?? false;
  }

  /// Shows a focused current-password confirmation dialog when an Email user's
  /// session requires recent re-authentication before permanent deletion.
  static Future<String?> showPasswordReauthDialog(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barrierLabel =
        MaterialLocalizations.of(context).modalBarrierDismissLabel;
    final navigator = Navigator.of(context, rootNavigator: true);
    final capturedThemes = InheritedTheme.capture(
      from: context,
      to: navigator.context,
    );

    final route = RawDialogRoute<String?>(
      barrierDismissible: true,
      barrierLabel: barrierLabel,
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.64 : 0.38),
      transitionDuration: const Duration(milliseconds: 210),
      pageBuilder: (dialogCtx, _, _) {
        return capturedThemes.wrap(
          const _DialogKeyboardLift(child: _PasswordReauthDialog()),
        );
      },
      transitionBuilder: (ctx, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );

    final res = await navigator.push<String?>(route);
    await route.completed;
    return res;
  }

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final TextEditingController _confirmCtrl = TextEditingController();

  bool get _isExactDeleteMatch => _confirmCtrl.text == 'DELETE';

  @override
  void dispose() {
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final typed = _confirmCtrl.text;
    final showCaseHint =
        typed.isNotEmpty && typed != 'DELETE' && typed.toUpperCase() == 'DELETE';

    return GlassCard(
      enableBlur: true,
      blurSigma: 14,
      borderRadius: GlassThemeTokens.modalRadius,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: tokens.dangerBg,
              shape: BoxShape.circle,
              border: Border.all(
                color: tokens.danger.withValues(alpha: 0.34),
                width: 1.2,
              ),
            ),
            child: Icon(
              LucideIcons.triangleAlert,
              size: 24,
              color: tokens.danger,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.authDeleteAccountConfirmTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.authDeleteAccountConfirmMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.48,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          GlassTextField(
            key: const ValueKey('delete_account_confirm_input'),
            controller: _confirmCtrl,
            label: l10n.authDeleteTypePrompt,
            hintText: 'DELETE',
            errorText: showCaseHint ? l10n.authDeleteUppercaseHint : null,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            autofocus: false,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_isExactDeleteMatch) {
                Navigator.of(context).pop(true);
              }
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: AppGlassButton(
                  label: l10n.cancel,
                  onPressed: () => Navigator.of(context).pop(false),
                  variant: AppGlassButtonVariant.glass,
                  height: 48,
                  fontSize: 14.5,
                  borderRadius: 14,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppGlassButton(
                  key: const ValueKey('delete_account_confirm_submit'),
                  label: l10n.authDeleteConfirmBtn,
                  onPressed: _isExactDeleteMatch
                      ? () => Navigator.of(context).pop(true)
                      : null,
                  variant: AppGlassButtonVariant.destructive,
                  filledDestructive: true,
                  tint: tokens.danger,
                  height: 48,
                  fontSize: 14.5,
                  borderRadius: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PasswordReauthDialog extends StatefulWidget {
  const _PasswordReauthDialog();

  @override
  State<_PasswordReauthDialog> createState() => _PasswordReauthDialogState();
}

class _PasswordReauthDialogState extends State<_PasswordReauthDialog> {
  final TextEditingController _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final canSubmit = _passwordCtrl.text.length >= 6;

    return GlassCard(
      enableBlur: true,
      blurSigma: 14,
      borderRadius: GlassThemeTokens.modalRadius,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: tokens.primarySoft,
              shape: BoxShape.circle,
              border: Border.all(
                color: tokens.primary.withValues(alpha: 0.32),
                width: 1.2,
              ),
            ),
            child: Icon(
              LucideIcons.shieldCheck,
              size: 22,
              color: tokens.primary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.authReauthTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.authReauthMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          GlassTextField(
            controller: _passwordCtrl,
            label: l10n.authPasswordLabel,
            hintText: l10n.authPasswordHint,
            prefixIcon: LucideIcons.lock,
            isPassword: true,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (canSubmit) {
                Navigator.of(context).pop(_passwordCtrl.text);
              }
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: AppGlassButton(
                  label: l10n.cancel,
                  onPressed: () => Navigator.of(context).pop(null),
                  variant: AppGlassButtonVariant.glass,
                  height: 48,
                  fontSize: 14.5,
                  borderRadius: 14,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppGlassButton(
                  label: l10n.authDeleteConfirmBtn,
                  onPressed: canSubmit
                      ? () => Navigator.of(context).pop(_passwordCtrl.text)
                      : null,
                  variant: AppGlassButtonVariant.destructive,
                  filledDestructive: true,
                  tint: tokens.danger,
                  height: 48,
                  fontSize: 14.5,
                  borderRadius: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DialogKeyboardLift extends StatelessWidget {
  const _DialogKeyboardLift({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Material(
              color: Colors.transparent,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
