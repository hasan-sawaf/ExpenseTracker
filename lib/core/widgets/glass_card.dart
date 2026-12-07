import 'dart:ui';

import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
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

/// Clean Apple iOS 26 / iOS 27 concentric modal sheet surface.
///
/// - **Zero top drag-bar line / zero harsh top border line**.
/// - On iOS: renders as a generously rounded floating concentric sheet
///   (`36px` radius inset cleanly above the home indicator, docking cleanly
///   when a keyboard is open) using native Apple sheet light/dark tones.
/// - Wraps children in [SheetNativeGlassGate] so dragging the sheet up or down
///   stays locked at 120 FPS while settled sheets showcase genuine native iOS
///   26/27 Liquid Glass buttons & segmented switches.
class GlassSheetSurface extends StatelessWidget {
  const GlassSheetSurface({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(22, 22, 22, 22),
    this.maxWidth = 520,
    this.maxHeightFactor = 0.88,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double maxWidth;
  final double maxHeightFactor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isIos = PlatformLiquidGlass.isIos(context);
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final isKeyboardOpen = viewInsetsBottom > 20;
    final maxHeight = MediaQuery.sizeOf(context).height * maxHeightFactor;

    final useFloatingIosCard = isIos && !isKeyboardOpen;
    final sheetRadius = useFloatingIosCard
        ? BorderRadius.circular(36)
        : const BorderRadius.vertical(top: Radius.circular(30));

    final surfaceColor = isDark
        ? const Color(0xFF1C1C1E)
        : const Color(0xFFFAFBFD);

    final outerPadding = useFloatingIosCard
        ? EdgeInsets.fromLTRB(
            10,
            0,
            10,
            safeBottom > 0 ? safeBottom * 0.45 + 6 : 12,
          )
        : EdgeInsets.only(bottom: viewInsetsBottom);

    return SheetNativeGlassGate(
      child: Padding(
        padding: outerPadding,
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              maxHeight: maxHeight,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: sheetRadius,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.52 : 0.16),
                    blurRadius: 34,
                    spreadRadius: 0,
                    offset: Offset(0, useFloatingIosCard ? 10 : -4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: sheetRadius,
                child: Material(
                  type: MaterialType.transparency,
                  child: SafeArea(
                    top: false,
                    bottom: !useFloatingIosCard,
                    child: Padding(
                      padding: padding,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
