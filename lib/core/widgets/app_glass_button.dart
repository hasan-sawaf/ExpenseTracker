import 'package:cupertino_native/cupertino_native.dart' show CNButtonStyle;
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/native_liquid_glass_controls.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic visual variants for [AppGlassButton].
enum AppGlassButtonVariant {
  /// Primary CTA: luminous Liquid Glass prominent pill on iOS,
  /// solid `FilledButton` on Android/Desktop.
  prominent,

  /// Secondary frosted Liquid Glass capsule with specular rim highlight.
  glass,

  /// Soft accent-tinted Liquid Glass capsule.
  tinted,

  /// Destructive action (Delete / Sign Out): crimson Liquid Glass capsule
  /// (or prominent crimson glass when `filledDestructive: true`).
  destructive,

  /// Minimal inline text action button.
  plain,
}

/// High-craft, 120 FPS platform-adaptive Liquid Glass push button.
///
/// Renders authentic iOS 26/27+ Liquid Glass capsule geometry, luminous top
/// specular highlight rims, smooth spring press-scale, and native haptics in
/// pure Flutter (zero `UiKitView` PlatformView compositor seams, zero clipped
/// text, and silky scrolling & modal-sheet drag performance).
class AppGlassButton extends StatefulWidget {
  const AppGlassButton({
    required this.label,
    required this.onPressed,
    this.variant = AppGlassButtonVariant.prominent,
    this.icon,
    this.sfSymbol,
    this.tint,
    this.height = 50.0,
    this.expand = true,
    this.isLoading = false,
    this.filledDestructive = false,
    this.borderRadius = 16.0,
    this.fontSize = 15.0,
    this.horizontalPadding,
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
  final bool filledDestructive;
  final double borderRadius;
  final double fontSize;
  final double? horizontalPadding;

  @override
  State<AppGlassButton> createState() => _AppGlassButtonState();
}

class _AppGlassButtonState extends State<AppGlassButton> {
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
    final isIos = PlatformLiquidGlass.isIos(context);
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

    // Authentic native Apple iOS 26 / iOS 27 Liquid Glass UIButton when on an
    // active visible tab / settled modal sheet. Plain inline text links render
    // directly in 120 FPS Flutter (no glass backing & zero UiKitView overhead).
    if (widget.variant != AppGlassButtonVariant.plain &&
        NativeGlassScope.canUseNative(context)) {
      final resolvedSf =
          widget.sfSymbol ?? defaultSfSymbolForIcon(widget.icon);
      final isOpaqueProminent =
          widget.variant == AppGlassButtonVariant.prominent ||
              (widget.variant == AppGlassButtonVariant.destructive &&
                  widget.filledDestructive);
      final Widget? backingPlaceholder = isOpaqueProminent
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.lerp(effectiveTint, Colors.white, 0.08)!,
                    effectiveTint,
                    Color.lerp(effectiveTint, Colors.black, 0.04)!,
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.22),
                  width: 1.0,
                ),
              ),
              child: Center(
                child: widget.isLoading
                    ? const CupertinoActivityIndicator(
                        color: Colors.white,
                        radius: 10,
                      )
                    : Text(
                        widget.label,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: widget.fontSize,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.15,
                          color: Colors.white,
                        ),
                      ),
              ),
            )
          : null;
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
        backingPlaceholder: backingPlaceholder,
      );
    }

    if (!isIos) {
      return _buildMaterialFallback(
        tokens: tokens,
        effectiveTint: effectiveTint,
        effectiveOnPressed: effectiveOnPressed,
      );
    }

    // Authentic iOS 26/27+ Liquid Glass capsule styling (pure 120 FPS Flutter)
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
      // Translucent luminous Apple iOS 26/27 Liquid Glass capsule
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

    Widget content;
    if (widget.isLoading) {
      content = CupertinoActivityIndicator(color: fgColor, radius: 10);
    } else {
      content = FittedBox(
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
              style: TextStyle(
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.15,
                color: fgColor,
              ),
            ),
          ],
        ),
      );
    }

    final pill = AnimatedOpacity(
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

    return pill;
  }

  Widget _buildMaterialFallback({
    required GlassThemeTokens tokens,
    required Color effectiveTint,
    required VoidCallback? effectiveOnPressed,
  }) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(widget.borderRadius),
    );
    final pad = EdgeInsets.symmetric(
      horizontal: widget.horizontalPadding ?? (widget.expand ? 18 : 14),
    );

    Widget buildLabelContent(Color fgColor) {
      if (widget.isLoading) {
        return SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: fgColor,
          ),
        );
      }
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: widget.fontSize + 2.0, color: fgColor),
              const SizedBox(width: 7),
            ],
            Text(
              widget.label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w700,
                color: fgColor,
              ),
            ),
          ],
        ),
      );
    }

    final Widget button = switch (widget.variant) {
      AppGlassButtonVariant.prominent => FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            backgroundColor: effectiveTint,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: pad,
            shape: shape,
          ),
          child: buildLabelContent(Colors.white),
        ),
      AppGlassButtonVariant.destructive when widget.filledDestructive =>
        FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            backgroundColor: effectiveTint,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: pad,
            shape: shape,
          ),
          child: buildLabelContent(Colors.white),
        ),
      AppGlassButtonVariant.destructive => OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: tokens.dangerBg.withValues(alpha: 0.45),
            foregroundColor: effectiveTint,
            padding: pad,
            side: BorderSide(color: effectiveTint.withValues(alpha: 0.35)),
            shape: shape,
          ),
          child: buildLabelContent(effectiveTint),
        ),
      AppGlassButtonVariant.tinted => FilledButton.tonal(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            backgroundColor: effectiveTint.withValues(alpha: 0.14),
            foregroundColor: effectiveTint,
            elevation: 0,
            padding: pad,
            shape: shape,
          ),
          child: buildLabelContent(effectiveTint),
        ),
      AppGlassButtonVariant.glass => OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: widget.tint != null
                ? widget.tint!.withValues(alpha: 0.12)
                : tokens.inputFill,
            foregroundColor: effectiveTint,
            padding: pad,
            side: BorderSide(
              color: widget.tint != null
                  ? widget.tint!.withValues(alpha: 0.34)
                  : tokens.glassBorderSubtle,
            ),
            shape: shape,
          ),
          child: buildLabelContent(effectiveTint),
        ),
      AppGlassButtonVariant.plain => TextButton(
          onPressed: effectiveOnPressed,
          style: TextButton.styleFrom(
            foregroundColor: effectiveTint,
            padding: pad,
            shape: shape,
          ),
          child: buildLabelContent(effectiveTint),
        ),
    };

    if (widget.expand) {
      return SizedBox(
        width: double.infinity,
        height: widget.height,
        child: button,
      );
    }
    return SizedBox(height: widget.height, child: button);
  }
}

/// High-craft, 120 FPS circular Liquid Glass icon button.
///
/// Renders a luminous frosted circular glass droplet with specular rim,
/// crisp icon, tactile spring scale, and haptic feedback — works identically
/// inside headers, cards, and modal sheets with zero `UiKitView` clipping.
class AppGlassIconButton extends StatefulWidget {
  const AppGlassIconButton({
    required this.icon,
    required this.sfSymbol,
    required this.onPressed,
    this.tooltip,
    this.tint,
    this.size = 40.0,
    this.iconSize = 18.0,
    this.style = CNButtonStyle.glass,
    this.backgroundColor,
    this.borderColor,
    super.key,
  });

  final IconData icon;
  final String sfSymbol;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? tint;
  final double size;
  final double iconSize;
  final CNButtonStyle style;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  State<AppGlassIconButton> createState() => _AppGlassIconButtonState();
}

class _AppGlassIconButtonState extends State<AppGlassIconButton> {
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
    final isIos = PlatformLiquidGlass.isIos(context);
    final effectiveTint = widget.tint ?? tokens.textPrimary;
    final isEnabled = widget.onPressed != null;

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
        sfSymbol: widget.sfSymbol,
        iconSize: widget.iconSize,
        tint: widget.tint,
        onPressed: widget.onPressed,
      );
      if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
        return Tooltip(message: widget.tooltip!, child: nativeBtn);
      }
      return nativeBtn;
    }

    final Widget button = AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: isEnabled ? 1.0 : 0.45,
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
                  if (isIos) HapticFeedback.lightImpact();
                  widget.onPressed!();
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
            child: Icon(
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

/// Maps common Lucide icons used across Liquid Glass buttons and segmented
/// controls to authentic Apple SF Symbols.
String? defaultSfSymbolForIcon(IconData? icon) {
  if (icon == null) return null;
  if (icon == LucideIcons.plus) return 'plus';
  if (icon == LucideIcons.circlePlus) return 'plus.circle';
  if (icon == LucideIcons.check) return 'checkmark';
  if (icon == LucideIcons.arrowLeftRight) return 'arrow.left.arrow.right';
  if (icon == LucideIcons.arrowDownLeft) return 'arrow.down.left';
  if (icon == LucideIcons.arrowUpRight) return 'arrow.up.right';
  if (icon == LucideIcons.pencil) return 'pencil';
  if (icon == LucideIcons.trash2) return 'trash';
  if (icon == LucideIcons.logOut) return 'rectangle.portrait.and.arrow.right';
  if (icon == LucideIcons.globe) return 'globe';
  if (icon == LucideIcons.sun) return 'sun.max';
  if (icon == LucideIcons.moon) return 'moon';
  if (icon == LucideIcons.calendar) return 'calendar';
  if (icon == LucideIcons.calendarCheck) return 'calendar.badge.checkmark';
  if (icon == LucideIcons.calendarRange) return 'calendar';
  if (icon == LucideIcons.rotateCcw) return 'arrow.counterclockwise';
  if (icon == LucideIcons.refreshCw) return 'arrow.clockwise';
  if (icon == LucideIcons.arrowRight) return 'arrow.right';
  if (icon == LucideIcons.arrowLeft) return 'arrow.left';
  if (icon == LucideIcons.briefcase) return 'briefcase';
  if (icon == LucideIcons.gift) return 'gift';
  if (icon == LucideIcons.wallet) return 'wallet.pass';
  if (icon == LucideIcons.receipt) return 'doc.text';
  if (icon == LucideIcons.slidersHorizontal) return 'slider.horizontal.3';
  if (icon == LucideIcons.sparkles) return 'sparkles';
  return null;
}
