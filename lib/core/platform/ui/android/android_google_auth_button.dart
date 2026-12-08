import 'dart:math' as math;

import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:material_ui/material_ui.dart';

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
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pure transparent 4-color Google "G" vector logo (zero background box/circle).
class GoogleLogoMark extends StatelessWidget {
  const GoogleLogoMark({this.size = 20, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final stroke = w * 0.21;
    final radius = (w - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(
      rect,
      -math.pi * 0.84,
      math.pi * 0.62,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );
    canvas.drawArc(
      rect,
      math.pi * 0.78,
      math.pi * 0.39,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    canvas.drawArc(
      rect,
      math.pi * 0.19,
      math.pi * 0.60,
      false,
      arcPaint(const Color(0xFF34A853)),
    );
    canvas.drawArc(
      rect,
      -math.pi * 0.03,
      math.pi * 0.24,
      false,
      arcPaint(const Color(0xFF4285F4)),
    );

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final barHeight = stroke * 0.96;
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx,
        center.dy - barHeight / 2,
        w / 2 - stroke * 0.05,
        barHeight,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
