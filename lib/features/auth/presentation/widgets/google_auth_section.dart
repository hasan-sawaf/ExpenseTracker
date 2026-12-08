import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/platform/ui/android/android_google_auth_button.dart';
import 'package:expense_tracker/core/platform/ui/ios/ios_google_auth_button.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Clean `──────── or ────────` divider + platform-isolated "Continue with
/// Google" button:
/// - **iOS 26 / iOS 27 (`ui/ios/`)**: Native Swift `UIButton.Configuration.glass()`
///   capsule with official 4-color Google "G" mark.
/// - **Android / Desktop / Web (`ui/android/`)**: Dedicated rounded Material
///   pill button.
class GoogleAuthSection extends StatelessWidget {
  const GoogleAuthSection({
    required this.isBusy,
    required this.onPressed,
    super.key,
  });

  final bool isBusy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final label = l10n.authContinueWithGoogle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Divider(
                height: 1,
                thickness: 1,
                color: tokens.glassBorderSubtle,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                l10n.authOrDivider,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.hintColor,
                ),
              ),
            ),
            Expanded(
              child: Divider(
                height: 1,
                thickness: 1,
                color: tokens.glassBorderSubtle,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (PlatformLiquidGlass.isIos(context))
          IosGoogleAuthButton(
            label: label,
            enabled: !isBusy,
            onPressed: onPressed,
          )
        else
          AndroidGoogleAuthButton(
            label: label,
            enabled: !isBusy,
            onPressed: onPressed,
          ),
      ],
    );
  }
}
