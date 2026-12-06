import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/auth/presentation/utils/auth_error_mapper.dart';
import 'package:expense_tracker/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final TextEditingController _emailCtrl = TextEditingController();
  String? _emailError;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    Get.find<AuthController>().clearError();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      setState(() => _emailError = l10n.authValidationEmailInvalid);
      return;
    }
    setState(() => _emailError = null);
    FocusScope.of(context).unfocus();

    final auth = Get.find<AuthController>();
    final ok = await auth.sendPasswordReset(email);
    if (!mounted) return;
    if (ok) {
      setState(() => _sent = true);
    }
  }

  void _goBack() {
    Get.find<AuthController>().clearError();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final auth = Get.find<AuthController>();

    return Obx(() {
      final isBusy = auth.isBusy.value;
      final errCode = auth.errorCode.value;
      final bannerError =
          errCode != null ? AuthErrorMapper.localize(errCode, l10n) : null;

      return AuthScaffold(
        title: l10n.authForgotTitle,
        subtitle: l10n.authForgotSubtitle,
        headerIllustrationAsset: AppAssets.authPasswordReset,
        errorBannerText: bannerError,
        successBannerText: _sent ? l10n.authResetEmailSent : null,
        onBack: _goBack,
        formChild: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassTextField(
              controller: _emailCtrl,
              label: l10n.authEmailLabel,
              hintText: l10n.authEmailHint,
              errorText: _emailError,
              prefixIcon: LucideIcons.mail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.email],
              enabled: !isBusy,
              onChanged: (_) {
                if (_emailError != null) setState(() => _emailError = null);
                if (_sent) setState(() => _sent = false);
                auth.clearError();
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: isBusy ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: isBusy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        l10n.authSendResetLinkBtn,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
        footer: TextButton(
          onPressed: isBusy ? null : _goBack,
          style: TextButton.styleFrom(foregroundColor: tokens.primary),
          child: Text(
            l10n.authBackToSignIn,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    });
  }
}
