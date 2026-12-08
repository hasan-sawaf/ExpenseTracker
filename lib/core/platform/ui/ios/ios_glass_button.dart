import 'package:cupertino_native/cupertino_native.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart'
    show AppGlassButtonVariant, defaultSfSymbolForIcon;
import 'package:expense_tracker/core/widgets/native_liquid_glass_controls.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated **iOS 26 / iOS 27 Liquid Glass** button implementation.
///
/// Strictly isolated from Android/Material UI:
/// - Mounts genuine native Swift `UIButton.Configuration.glass()` /
///   `.prominentGlass()` (`NativeLiquidGlassButton`) whenever
///   [NativeGlassScope.canUseNative] is true.
/// - For plain inline links or explicitly non-native iOS scopes (e.g. Auth form
///   submit buttons), renders an authentic iOS Liquid Glass pill capsule with
///   zero Material button widgets.
class IosGlassButton extends StatefulWidget {
  const IosGlassButton({
    required this.label,
    required this.onPressed,
    this.variant = AppGlassButtonVariant.prominent,
    this.icon,
    this.sfSymbol,
    this.tint,
    this.height = 50,
    this.expand = true,
    this.isLoading = false,
    this.fontSize = 15,
    this.horizontalPadding,
    this.filledDestructive = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppGlassButtonVariant variant;
  final IconData? icon;
  final String? sfSymbol;
  final Color? tint;
  final double height;
  final bool expand;
  final bool isLoading;
  final double fontSize;
  final double? horizontalPadding;
  final bool filledDestructive;

  @override
  State<IosGlassButton> createState() => _IosGlassButtonState();
}

class _IosGlassButtonState extends State<IosGlassButton> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed != next && mounted) {
      setState(() => _pressed = next);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveOnPressed = widget.isLoading ? null : widget.onPressed;
    final isEnabled = effectiveOnPressed != null;

    final Color effectiveTint = switch (widget.variant) {
      AppGlassButtonVariant.destructive => widget.tint ?? tokens.danger,
      AppGlassButtonVariant.glass => widget.tint ?? tokens.textPrimary,
      AppGlassButtonVariant.prominent ||
      AppGlassButtonVariant.tinted ||
      AppGlassButtonVariant.plain =>
        widget.tint ?? tokens.primary,
    };

    if (widget.variant != AppGlassButtonVariant.plain &&
        NativeGlassScope.canUseNative(context)) {
      final resolvedSf =
          widget.sfSymbol ?? defaultSfSymbolForIcon(widget.icon);
      return NativeLiquidGlassButton(
        label: widget.label,
        variantName: widget.variant.name,
        height: widget.height,
        fontSize: widget.fontSize,
        expand: widget.expand,
        onPressed: effectiveOnPressed,
        sfSymbol: resolvedSf,
        iconSize: (widget.fontSize + 0.5).clamp(13.0, 17.0),
        tint: widget.variant == AppGlassButtonVariant.glass
            ? widget.tint
            : effectiveTint,
        filledDestructive: widget.filledDestructive,
        isLoading: widget.isLoading,
        horizontalPadding: widget.horizontalPadding,
      );
    }

    // Pure 120 FPS iOS Liquid Glass capsule (never Material/Android styling)
    final isProminent = widget.variant == AppGlassButtonVariant.prominent ||
        (widget.variant == AppGlassButtonVariant.destructive &&
            widget.filledDestructive);
    final isPlain = widget.variant == AppGlassButtonVariant.plain;
    final capsuleRadius = BorderRadius.circular(999);
    final pad = EdgeInsets.symmetric(
      horizontal: widget.horizontalPadding ?? (widget.expand ? 18 : 14),
    );

    final Color fgColor;
    final Gradient? bgGradient;
    final Color? borderColor;
    final List<BoxShadow>? shadows;

    if (isProminent) {
      fgColor = Colors.white;
      final topLight = Color.lerp(
        effectiveTint,
        Colors.white,
        _pressed ? 0.24 : 0.16,
      )!;
      final midTone = Color.lerp(
        effectiveTint,
        Colors.white,
        _pressed ? 0.08 : 0.0,
      )!;
      final bottomRich = Color.lerp(effectiveTint, Colors.black, 0.08)!;
      bgGradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.45, 1.0],
        colors: [topLight, midTone, bottomRich],
      );
      borderColor = Colors.white.withValues(alpha: isDark ? 0.24 : 0.34);
      shadows = [
        BoxShadow(
          color: effectiveTint.withValues(alpha: isDark ? 0.34 : 0.24),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
    } else if (isPlain) {
      fgColor = _pressed && isEnabled
          ? effectiveTint.withValues(alpha: 0.68)
          : effectiveTint;
      bgGradient = null;
      borderColor = null;
      shadows = null;
    } else if (widget.variant == AppGlassButtonVariant.tinted ||
        widget.variant == AppGlassButtonVariant.destructive) {
      fgColor = effectiveTint;
      bgGradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          effectiveTint.withValues(alpha: isDark ? 0.20 : 0.15),
          effectiveTint.withValues(alpha: isDark ? 0.13 : 0.09),
        ],
      );
      borderColor = effectiveTint.withValues(alpha: isDark ? 0.26 : 0.24);
      shadows = [
        BoxShadow(
          color: effectiveTint.withValues(alpha: isDark ? 0.14 : 0.08),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ];
    } else {
      final hasCustomTint = widget.tint != null;
      fgColor = hasCustomTint ? effectiveTint : tokens.textPrimary;
      bgGradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: hasCustomTint
            ? [
                effectiveTint.withValues(alpha: isDark ? 0.20 : 0.14),
                effectiveTint.withValues(alpha: isDark ? 0.12 : 0.08),
              ]
            : isDark
                ? const [Color(0x9A3A3A3E), Color(0x78242428)]
                : const [Color(0xB8FFFFFF), Color(0x88F8FAFC)],
      );
      borderColor = hasCustomTint
          ? effectiveTint.withValues(alpha: isDark ? 0.28 : 0.24)
          : isDark
              ? Colors.white.withValues(alpha: 0.20)
              : Colors.white.withValues(alpha: 0.85);
      shadows = [
        BoxShadow(
          color: (hasCustomTint ? effectiveTint : const Color(0xFF0F172A))
              .withValues(alpha: isDark ? 0.24 : 0.07),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];
    }

    final Widget content = widget.isLoading
        ? CupertinoActivityIndicator(color: fgColor, radius: 10)
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(
                    widget.icon,
                    size: (widget.fontSize + 1.5).clamp(13.0, 18.0),
                    color: fgColor,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  widget.label,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTheme.resolveTextStyle(
                    context,
                    TextStyle(
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.15,
                      color: fgColor,
                    ),
                  ),
                ),
              ],
            ),
          );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: isEnabled || widget.isLoading ? 1.0 : 0.48,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 95),
        curve: Curves.easeOutCubic,
        scale: _pressed && isEnabled ? (isPlain ? 0.985 : 0.965) : 1.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: isEnabled ? (_) => _setPressed(true) : null,
          onTapUp: isEnabled ? (_) => _setPressed(false) : null,
          onTapCancel: isEnabled ? () => _setPressed(false) : null,
          onTap: isEnabled
              ? () {
                  _setPressed(false);
                  HapticFeedback.lightImpact();
                  effectiveOnPressed();
                }
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            height: widget.height,
            width: widget.expand ? double.infinity : null,
            padding: pad,
            alignment: widget.expand ? Alignment.center : null,
            decoration: BoxDecoration(
              borderRadius: capsuleRadius,
              gradient: bgGradient,
              border: borderColor != null
                  ? Border.all(color: borderColor, width: 1.0)
                  : null,
              boxShadow: shadows,
            ),
            child: widget.expand
                ? content
                : Center(widthFactor: 1, child: content),
          ),
        ),
      ),
    );
  }
}

/// Dedicated **iOS 26 / iOS 27 Liquid Glass** circular icon button.
class IosGlassIconButton extends StatefulWidget {
  const IosGlassIconButton({
    required this.icon,
    required this.sfSymbol,
    required this.onPressed,
    this.tooltip,
    this.size = 40,
    this.iconSize = 18,
    this.tint,
    this.backgroundColor,
    this.borderColor,
    this.style = CNButtonStyle.glass,
    this.isLoading = false,
    super.key,
  });

  final IconData icon;
  final String sfSymbol;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? tint;
  final Color? backgroundColor;
  final Color? borderColor;
  final CNButtonStyle style;
  final bool isLoading;

  @override
  State<IosGlassIconButton> createState() => _IosGlassIconButtonState();
}

class _IosGlassIconButtonState extends State<IosGlassIconButton> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed != next && mounted) {
      setState(() => _pressed = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveTint = widget.tint ?? tokens.textPrimary;
    final effectiveOnPressed = widget.isLoading ? null : widget.onPressed;
    final isEnabled = effectiveOnPressed != null;

    if (NativeGlassScope.canUseNative(context)) {
      final nativeBtn = NativeLiquidGlassButton(
        label: '',
        variantName: widget.style == CNButtonStyle.prominentGlass
            ? 'prominent'
            : 'glass',
        height: widget.size,
        fixedWidth: widget.size,
        fontSize: 14,
        expand: false,
        isIconOnly: true,
        isLoading: widget.isLoading,
        sfSymbol: widget.sfSymbol,
        iconSize: widget.iconSize,
        tint: widget.tint,
        onPressed: effectiveOnPressed,
      );
      if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
        return Tooltip(message: widget.tooltip!, child: nativeBtn);
      }
      return nativeBtn;
    }

    final Widget button = AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: isEnabled || widget.isLoading ? 1.0 : 0.45,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOutCubic,
        scale: _pressed && isEnabled ? 0.92 : 1.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: isEnabled ? (_) => _setPressed(true) : null,
          onTapUp: isEnabled ? (_) => _setPressed(false) : null,
          onTapCancel: isEnabled ? () => _setPressed(false) : null,
          onTap: isEnabled
              ? () {
                  HapticFeedback.lightImpact();
                  effectiveOnPressed();
                }
              : null,
          child: Container(
            width: widget.size,
            height: widget.size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.backgroundColor,
              gradient: widget.backgroundColor != null
                  ? null
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? const [Color(0x9A3A3A3E), Color(0x78242428)]
                          : const [Color(0xB8FFFFFF), Color(0x88F8FAFC)],
                    ),
              border: Border.all(
                color: widget.borderColor ??
                    (isDark
                        ? Colors.white.withValues(alpha: 0.20)
                        : Colors.white.withValues(alpha: 0.85)),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.shadowColor.withValues(
                    alpha: isDark ? 0.24 : 0.07,
                  ),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: widget.isLoading
                ? CupertinoActivityIndicator(
                    color: effectiveTint,
                    radius: (widget.iconSize * 0.48).clamp(7.5, 10.0),
                  )
                : Icon(
                    widget.icon,
                    size: widget.iconSize,
                    color: effectiveTint,
                  ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

/// Dedicated **iOS 26 / iOS 27 Liquid Glass** pill button.
class IosGlassPillButton extends StatelessWidget {
  const IosGlassPillButton({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.enabled = true,
    this.icon,
    this.sfSymbol,
    this.tintColor,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool enabled;
  final IconData? icon;
  final String? sfSymbol;
  final Color? tintColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final accent = tintColor ?? tokens.primary;
    final variant = selected
        ? AppGlassButtonVariant.prominent
        : (tintColor != null
            ? AppGlassButtonVariant.tinted
            : AppGlassButtonVariant.glass);

    return IosGlassButton(
      label: label,
      icon: icon,
      sfSymbol: sfSymbol,
      variant: variant,
      tint: selected ? accent : tintColor,
      height: compact ? 36.0 : 40.0,
      expand: false,
      fontSize: compact ? 12.5 : 13.5,
      horizontalPadding: compact ? 12.0 : 14.0,
      onPressed: enabled ? onTap : null,
    );
  }
}
