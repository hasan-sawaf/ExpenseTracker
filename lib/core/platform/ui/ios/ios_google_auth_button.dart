import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/platform/ui/android/android_google_auth_button.dart'
    show GoogleLogoMark;
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/native_liquid_glass_controls.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated **iOS 26 / iOS 27 Native Liquid Glass** "Continue with Google"
/// capsule button.
///
/// On iOS 26/27, mounts a genuine native Swift `UIButton.Configuration.glass()`
/// capsule with our retina 4-color Google "G" mark (`sfSymbol: 'brand.google'`).
/// On legacy iOS (< 26), renders an iOS-styled translucent pill capsule.
class IosGoogleAuthButton extends StatefulWidget {
  const IosGoogleAuthButton({
    required this.label,
    required this.enabled,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  State<IosGoogleAuthButton> createState() => _IosGoogleAuthButtonState();
}

class _IosGoogleAuthButtonState extends State<IosGoogleAuthButton> {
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
    if (NativeGlassScope.canUseNative(context)) {
      return NativeLiquidGlassButton(
        key: const ValueKey('google_liquid_glass_btn'),
        label: widget.label,
        variantName: 'glass',
        height: 54,
        fontSize: 15,
        expand: true,
        sfSymbol: 'brand.google',
        iconSize: 20,
        onPressed: widget.enabled ? widget.onPressed : null,
      );
    }

    // Legacy iOS (< 26) translucent glass capsule (zero Material widgets)
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final capsuleRadius = BorderRadius.circular(GlassThemeTokens.pillRadius);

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
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? const [Color(0xA83C3C42), Color(0x80222228)]
                      : const [Color(0xDEFFFFFF), Color(0xA8F1F5F9)],
                ),
                borderRadius: capsuleRadius,
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.22)
                      : Colors.white.withValues(alpha: 0.92),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A)
                        .withValues(alpha: isDark ? 0.28 : 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const GoogleLogoMark(size: 20),
                      const SizedBox(width: 11),
                      Text(
                        widget.label,
                        maxLines: 1,
                        softWrap: false,
                        style: AppTheme.resolveTextStyle(
                          context,
                          TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.15,
                            color: tokens.textPrimary,
                          ),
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
