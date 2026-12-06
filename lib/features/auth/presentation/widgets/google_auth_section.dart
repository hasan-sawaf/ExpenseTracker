import 'dart:math' as math;

import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Clean `──────── or ────────` divider + Liquid Glass "Continue with Google" button
/// using the official 4-color Google "G" mark with NO background box.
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
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: isBusy ? null : onPressed,
            style: OutlinedButton.styleFrom(
              backgroundColor: tokens.inputFill,
              foregroundColor: tokens.textPrimary,
              side: BorderSide(color: tokens.glassBorderSubtle, width: 1.2),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _GoogleLogoMark(size: 20),
                const SizedBox(width: 11),
                Text(
                  l10n.authContinueWithGoogle,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Pure transparent 4-color Google "G" vector logo (zero background box/circle).
class _GoogleLogoMark extends StatelessWidget {
  const _GoogleLogoMark({this.size = 20});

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

    // Official Google 4-color arc segments
    // Red (top-left -> top-right)
    canvas.drawArc(
      rect,
      -math.pi * 0.84,
      math.pi * 0.62,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );
    // Yellow (left)
    canvas.drawArc(
      rect,
      math.pi * 0.78,
      math.pi * 0.39,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    // Green (bottom)
    canvas.drawArc(
      rect,
      math.pi * 0.19,
      math.pi * 0.60,
      false,
      arcPaint(const Color(0xFF34A853)),
    );
    // Blue (right bottom curve)
    canvas.drawArc(
      rect,
      -math.pi * 0.03,
      math.pi * 0.24,
      false,
      arcPaint(const Color(0xFF4285F4)),
    );

    // Blue horizontal crossbar of the "G"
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
