import 'dart:ui';

import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Reusable Liquid Glass surface with luminous border, translucent sheen, and shadow.
///
/// Performance note: [enableBlur] defaults to `false` for scrolling list cards so
/// mid-range Android GPUs (OpenGLES) stay locked at 60/120 FPS without per-card
/// `BackdropFilter` offscreen passes. Enable `enableBlur: true` selectively on
/// fixed floating chrome (such as the floating bottom nav bar or modal sheets).
class GlassCard extends StatelessWidget {
  const GlassCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = GlassThemeTokens.cardRadius,
    this.blurSigma = 10,
    this.enableBlur = false,
    this.gradientColors,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;
  final bool enableBlur;
  final List<Color>? gradientColors;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final radius = BorderRadius.circular(borderRadius);

    final decoration = BoxDecoration(
      borderRadius: radius,
      border: Border.all(color: borderColor ?? tokens.glassBorder),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: gradientColors ??
            [tokens.glassGradientStart, tokens.glassGradientEnd],
      ),
    );

    final surface = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );

    if (!enableBlur) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: tokens.shadowColor,
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: surface,
      );
    }

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: tokens.shadowColor,
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: surface,
          ),
        ),
      ),
    );
  }
}
