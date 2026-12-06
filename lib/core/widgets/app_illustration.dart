import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Reusable Liquid Glass illustration frame that renders precached bundled PNG
/// graphics with a soft ambient radial halo, `gaplessPlayback`, and zero
/// abrupt pop-in in both light and dark themes.
class AppIllustration extends StatelessWidget {
  const AppIllustration({
    required this.assetPath,
    this.size = 128,
    this.haloColor,
    super.key,
  });

  final String assetPath;
  final double size;
  final Color? haloColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final tint = haloColor ?? tokens.primary;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            tint.withValues(alpha: 0.14),
            tint.withValues(alpha: 0.0),
          ],
        ),
      ),
      child: Image(
        image: AppAssets.providerFor(assetPath),
        width: size,
        height: size,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            child: child,
          );
        },
      ),
    );
  }
}
