import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/app_version_footer.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/auth/presentation/utils/auth_error_mapper.dart';
import 'package:expense_tracker/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:expense_tracker/features/auth/presentation/widgets/google_auth_section.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  String? _emailError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    Get.find<AuthController>().clearError();
  }

  void _openAuthSubpage(String routePath) {
    Get.find<AuthController>().clearError();
    FocusScope.of(context).unfocus();
    context.push(routePath);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  bool _validate(AppLocalizations l10n) {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    String? emailErr;
    String? passErr;

    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      emailErr = l10n.authValidationEmailInvalid;
    }
    if (password.length < 6) {
      passErr = l10n.authValidationPasswordShort;
    }

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
    });
    return emailErr == null && passErr == null;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_validate(l10n)) return;
    FocusScope.of(context).unfocus();

    final auth = Get.find<AuthController>();
    final ok = await auth.signIn(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      showAppToast(context, l10n.authSignedInWelcome(auth.firstName));
    }
  }

  Future<void> _signInWithGoogle() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    final auth = Get.find<AuthController>();
    final settings = Get.find<AppSettingsController>();

    final ok = await auth.signInWithGoogle(
      defaultDailyRate: settings.dailyRate,
    );
    if (!mounted) return;
    if (ok) {
      showAppToast(context, l10n.authSignedInWelcome(auth.firstName));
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
        title: l10n.authWelcomeBack,
        subtitle: l10n.authLoginSubtitle,
        errorBannerText: bannerError,
        formChild: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassTextField(
                controller: _emailCtrl,
                label: l10n.authEmailLabel,
                hintText: l10n.authEmailHint,
                errorText: _emailError,
                prefixIcon: LucideIcons.mail,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.email],
                enabled: !isBusy,
                onChanged: (_) {
                  if (_emailError != null) setState(() => _emailError = null);
                  auth.clearError();
                },
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              const SizedBox(height: 16),
              GlassTextField(
                controller: _passwordCtrl,
                focusNode: _passwordFocus,
                label: l10n.authPasswordLabel,
                hintText: l10n.authPasswordHint,
                errorText: _passwordError,
                prefixIcon: LucideIcons.lock,
                isPassword: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !isBusy,
                onChanged: (_) {
                  if (_passwordError != null) {
                    setState(() => _passwordError = null);
                  }
                  auth.clearError();
                },
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: AppGlassButton(
                  label: l10n.authForgotPasswordLink,
                  variant: AppGlassButtonVariant.plain,
                  tint: tokens.primary,
                  height: 34,
                  expand: false,
                  fontSize: 13,
                  horizontalPadding: 8,
                  onPressed: isBusy
                      ? null
                      : () => _openAuthSubpage(AppRoutes.forgotPassword),
                ),
              ),
              const SizedBox(height: 14),
              AppGlassButton(
                label: l10n.authSignInBtn,
                variant: AppGlassButtonVariant.prominent,
                tint: tokens.primary,
                height: 54,
                fontSize: 15.5,
                borderRadius: GlassThemeTokens.pillRadius,
                isLoading: isBusy,
                onPressed: _submit,
              ),
              GoogleAuthSection(
                isBusy: isBusy,
                onPressed: _signInWithGoogle,
              ),
            ],
          ),
        ),
        footer: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Text(
                  l10n.authNoAccountPrompt,
                  style: TextStyle(fontSize: 14, color: tokens.textMuted),
                ),
                AppGlassButton(
                  label: l10n.authCreateAccountBtn,
                  variant: AppGlassButtonVariant.plain,
                  tint: tokens.primary,
                  height: 34,
                  expand: false,
                  fontSize: 14,
                  horizontalPadding: 6,
                  onPressed: isBusy
                      ? null
                      : () => _openAuthSubpage(AppRoutes.register),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const AppVersionFooter(),
          ],
        ),
      );
    });
  }
}
