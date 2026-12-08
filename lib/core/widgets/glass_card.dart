import 'dart:ui';

import 'package:expense_tracker/core/platform/native_glass_scope.dart';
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

/// Clean, flush edge-to-edge modal bottom sheet surface with a standard native
/// top drag-handle grabber pill.
///
/// - **Zero side or bottom gaps on mobile**: spans 100% edge-to-edge width and
///   docks flush to the bottom edge (extending seamlessly beneath the home
///   indicator while padding inner content cleanly above it).
/// - On tablets / desktop (`>= 640px`), centers cleanly up to [maxWidth].
/// - Displays a subtle centered grabber rectangle at the top of the sheet.
/// - Wraps children in [SheetNativeGlassGate] so dragging the sheet up or down
///   stays locked at 120 FPS while settled sheets showcase genuine native iOS
///   26/27 Liquid Glass buttons & segmented switches.
class GlassSheetSurface extends StatelessWidget {
  const GlassSheetSurface({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(22, 22, 22, 22),
    this.maxWidth = 560,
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
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final screenSize = MediaQuery.sizeOf(context);
    final maxHeight = screenSize.height * maxHeightFactor;
    final isWideLayout = screenSize.width >= 640;

    const sheetRadius = BorderRadius.vertical(top: Radius.circular(28));

    final surfaceColor = isDark
        ? const Color(0xFF1C1C1E)
        : const Color(0xFFFAFBFD);

    final grabberColor = isDark
        ? Colors.white.withValues(alpha: 0.28)
        : const Color(0xFFCBD5E1);

    final resolvedPadding = padding.resolve(Directionality.of(context));
    final contentPadding = EdgeInsets.fromLTRB(
      resolvedPadding.left,
      (resolvedPadding.top - 8).clamp(8.0, double.infinity),
      resolvedPadding.right,
      resolvedPadding.bottom,
    );

    return SheetNativeGlassGate(
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsetsBottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isWideLayout ? maxWidth : double.infinity,
              maxHeight: maxHeight,
            ),
            child: SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: sheetRadius,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.50 : 0.16,
                      ),
                      blurRadius: 30,
                      spreadRadius: 0,
                      offset: const Offset(0, -6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: sheetRadius,
                  child: Material(
                    type: MaterialType.transparency,
                    child: SafeArea(
                      top: false,
                      bottom: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Standard native sheet grabber pill at top center
                          Padding(
                            padding: const EdgeInsets.only(top: 10, bottom: 2),
                            child: Center(
                              child: Container(
                                key: const ValueKey('sheet_drag_handle'),
                                width: 40,
                                height: 4.5,
                                decoration: BoxDecoration(
                                  color: grabberColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                          Flexible(
                            child: Padding(
                              padding: contentPadding,
                              child: child,
                            ),
                          ),
                        ],
                      ),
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
