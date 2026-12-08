import 'dart:math' as math;

import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Clean `──────── or ────────` divider + fully rounded iOS Liquid Glass
/// "Continue with Google" capsule button using the official 4-color Google "G"
/// vector mark with zero background box.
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
        _GoogleLiquidGlassButton(
          label: l10n.authContinueWithGoogle,
          enabled: !isBusy,
          onPressed: onPressed,
        ),
      ],
    );
  }
}

/// Fully rounded (`999px` pill) 120 FPS iOS Liquid Glass button for Google
/// authentication with luminous top specular sheen, frosted rim border, and
/// tactile spring press feedback.
class _GoogleLiquidGlassButton extends StatefulWidget {
  const _GoogleLiquidGlassButton({
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  State<_GoogleLiquidGlassButton> createState() =>
      _GoogleLiquidGlassButtonState();
}

class _GoogleLiquidGlassButtonState extends State<_GoogleLiquidGlassButton> {
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_pressed && route != null && !route.isCurrent) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final capsuleRadius = BorderRadius.circular(GlassThemeTokens.pillRadius);

    final bgGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0.0, 0.5, 1.0],
      colors: isDark
          ? [
              Color(_pressed ? 0xBD4A4A50 : 0xA83C3C42),
              Color(_pressed ? 0xA634343A : 0x902C2C32),
              Color(_pressed ? 0x9426262C : 0x80222228),
            ]
          : [
              Color(_pressed ? 0xF5FFFFFF : 0xDEFFFFFF),
              Color(_pressed ? 0xE6F8FAFC : 0xC4F8FAFC),
              Color(_pressed ? 0xD4F1F5F9 : 0xA8F1F5F9),
            ],
    );

    final borderColor = isDark
        ? Colors.white.withValues(alpha: _pressed ? 0.30 : 0.22)
        : Colors.white.withValues(alpha: 0.92);

    final shadows = [
      BoxShadow(
        color: const Color(0xFF0F172A).withValues(alpha: isDark ? 0.28 : 0.08),
        blurRadius: 14,
        offset: const Offset(0, 5),
      ),
    ];

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: widget.enabled
            ? (_) => setState(() => _pressed = false)
            : null,
        onTapCancel: widget.enabled
            ? () => setState(() => _pressed = false)
            : null,
        onTap: widget.enabled
            ? () {
                if (_pressed) setState(() => _pressed = false);
                HapticFeedback.lightImpact();
                widget.onPressed();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed && widget.enabled ? 0.975 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: widget.enabled ? 1.0 : 0.55,
            duration: const Duration(milliseconds: 140),
            child: Container(
              key: const ValueKey('google_liquid_glass_btn'),
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: bgGradient,
                borderRadius: capsuleRadius,
                border: Border.all(color: borderColor, width: 1.0),
                boxShadow: shadows,
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const _GoogleLogoMark(size: 20),
                      const SizedBox(width: 11),
                      Text(
                        widget.label,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.15,
                          color: tokens.textPrimary,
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
