import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/app_version_service.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:material_ui/material_ui.dart';

/// Clean, understated centered application version footer displaying strictly
/// the 3-part semantic version (`1.0.0`, no `+build` suffix).
class AppVersionFooter extends StatelessWidget {
  const AppVersionFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final version = AppVersionService.version;

    return Center(
      child: Container(
        key: const ValueKey('app_version_footer'),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        decoration: BoxDecoration(
          color: tokens.textMuted.withValues(alpha: 0.065),
          borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
          border: Border.all(
            color: tokens.glassBorderSubtle,
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l10n.appVersionLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: tokens.hintColor,
                height: 1.2,
              ),
            ),
            const SizedBox(width: 5),
            LtrNumberText(
              version,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.25,
                color: tokens.textMuted,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
