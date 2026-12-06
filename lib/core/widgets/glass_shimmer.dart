import 'package:material_ui/material_ui.dart';

/// Lightweight, zero-dependency Apple Liquid Glass shimmer skeleton wrapper.
///
/// Sweeps a soft translucent highlight across descendant [ShimmerBox] shapes
/// cleanly in both Light and Dark themes.
class GlassShimmer extends StatefulWidget {
  const GlassShimmer({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  State<GlassShimmer> createState() => _GlassShimmerState();
}

class _GlassShimmerState extends State<GlassShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final highlightColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC);

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = (_controller.value * 2.4) - 1.2;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 + slide, -0.25),
              end: Alignment(0.2 + slide, 0.25),
              colors: [
                baseColor.withValues(alpha: 0.0),
                highlightColor.withValues(alpha: isDark ? 0.55 : 0.85),
                baseColor.withValues(alpha: 0.0),
              ],
              stops: const [0.1, 0.5, 0.9],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

/// Clean rounded placeholder block designed to be rendered inside [GlassShimmer].
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    required this.height,
    this.width,
    this.borderRadius = 10,
    super.key,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}
