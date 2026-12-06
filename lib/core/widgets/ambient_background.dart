import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Multi-radial pastel ambient background behind all Liquid Glass surfaces.
/// Wrapped in a [RepaintBoundary] so the gradient canvas is cached once on the GPU
/// and never repainted during scrolling.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    return ColoredBox(
      color: tokens.canvasBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: IgnorePointer(
              child: CustomPaint(
                isComplex: true,
                willChange: false,
                painter: _AmbientBlobsPainter(tokens: tokens),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AmbientBlobsPainter extends CustomPainter {
  const _AmbientBlobsPainter({required this.tokens});

  final GlassThemeTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final maxDim = size.longestSide;
    _drawBlob(
      canvas,
      Offset(size.width * 0.10, size.height * 0.08),
      maxDim * 0.42,
      tokens.blob1,
    );
    _drawBlob(
      canvas,
      Offset(size.width * 0.88, size.height * 0.12),
      maxDim * 0.40,
      tokens.blob2,
    );
    _drawBlob(
      canvas,
      Offset(size.width * 0.82, size.height * 0.88),
      maxDim * 0.44,
      tokens.blob3,
    );
    _drawBlob(
      canvas,
      Offset(size.width * 0.16, size.height * 0.84),
      maxDim * 0.42,
      tokens.blob4,
    );
  }

  void _drawBlob(Canvas canvas, Offset center, double radius, Color color) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(rect);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AmbientBlobsPainter oldDelegate) =>
      oldDelegate.tokens != tokens;
}
