import 'package:expense_tracker/core/config/env_config.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Liquid Glass bottom sheet for managing the Firebase Auth session
/// (Anonymous session status, Sign In, or Upgrade Anonymous Account to Email/Password).
class AuthAccountSheet extends StatefulWidget {
  const AuthAccountSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AuthAccountSheet(),
    );
  }

  @override
  State<AuthAccountSheet> createState() => _AuthAccountSheetState();
}

class _AuthAccountSheetState extends State<AuthAccountSheet> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isRegisterMode = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final authCtrl = Get.find<AuthController>();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 12, 12, bottomInset + 16),
      child: GlassCard(
        borderRadius: GlassThemeTokens.modalRadius,
        child: Obx(() {
          final isReady = authCtrl.isFirebaseReady;
          final isAnon = authCtrl.isAnonymous;
          final email = authCtrl.email;
          final busy = authCtrl.isBusy.value;
          final err = authCtrl.errorMessage.value;

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.wallet, color: tokens.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Firebase Account & Sync',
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.glassSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.glassBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        !isReady
                            ? 'Local Preview Mode (Desktop / Unconfigured)'
                            : isAnon
                                ? 'Anonymous Cloud Session'
                                : 'Signed in as $email',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        !isReady
                            ? 'Run on Android/iOS with Firebase initialized to sync with Firebase Data Connect.'
                            : 'Project: ${EnvConfig.firebaseProjectId} · UID: ${authCtrl.uid ?? "—"}',
                        style: TextStyle(fontSize: 12, color: tokens.textMuted),
                      ),
                    ],
                  ),
                ),
                if (isReady && !isAnon) ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.danger,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: busy
                        ? null
                        : () async {
                            await authCtrl.signOut();
                            if (context.mounted) {
                              showAppToast(context, 'Signed out');
                              Navigator.of(context).pop();
                            }
                          },
                    icon: const Icon(LucideIcons.x, size: 16),
                    label: const Text('Sign Out'),
                  ),
                ],
                if (isReady && isAnon) ...[
                  const SizedBox(height: 14),
                  GlassSegmentedControl<bool>(
                    expand: true,
                    selected: _isRegisterMode,
                    onChanged: (v) => setState(() => _isRegisterMode = v),
                    segments: const [
                      GlassSegment(value: true, label: 'Save Account'),
                      GlassSegment(value: false, label: 'Sign In'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      hintText: 'you@example.com',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                    ),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      err,
                      style: TextStyle(color: tokens.danger, fontSize: 12.5),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.primary,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: busy
                        ? null
                        : () async {
                            final ok = _isRegisterMode
                                ? await authCtrl.registerOrUpgrade(
                                    _emailCtrl.text,
                                    _passwordCtrl.text,
                                  )
                                : await authCtrl.signIn(
                                    _emailCtrl.text,
                                    _passwordCtrl.text,
                                  );
                            if (ok && context.mounted) {
                              showAppToast(
                                context,
                                _isRegisterMode
                                    ? 'Account linked to cloud'
                                    : 'Signed in successfully',
                              );
                              Navigator.of(context).pop();
                            }
                          },
                    child: busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isRegisterMode
                                ? 'Link Email & Sync Data'
                                : 'Sign In',
                          ),
                  ),
                ],
              ],
            ),
          );
        }),
      ),
    );
  }
}
