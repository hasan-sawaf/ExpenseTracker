import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/google_logo_mark.dart';
import 'package:material_ui/material_ui.dart';

export 'package:expense_tracker/core/widgets/google_logo_mark.dart';

/// Dedicated **Android / Material / Desktop / Web** fully rounded "Continue
/// with Google" pill button (zero iOS UIKit imports).
class AndroidGoogleAuthButton extends StatelessWidget {
  const AndroidGoogleAuthButton({
    required this.label,
    required this.enabled,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 54,
      child: OutlinedButton(
        key: const ValueKey('google_liquid_glass_btn'),
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: isDark
              ? const Color(0x992C2C34)
              : Colors.white.withValues(alpha: 0.86),
          foregroundColor: tokens.textPrimary,
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.18)
                : tokens.glassBorder,
            width: 1.1,
          ),
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const GoogleLogoMark(size: 20),
              const SizedBox(width: 11),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: AppTheme.resolveTextStyle(
                  context,
                  TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
