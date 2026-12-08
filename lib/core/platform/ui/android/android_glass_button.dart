import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart'
    show AppGlassButtonVariant;
import 'package:material_ui/material_ui.dart';

/// Dedicated **Android / Material / Desktop / Web** button implementation.
///
/// Strictly isolated from iOS UIKit / `UiKitView` code so Material controls
/// never leak into iOS 26/27 Liquid Glass rendering paths.
class AndroidGlassButton extends StatelessWidget {
  const AndroidGlassButton({
    required this.label,
    required this.onPressed,
    this.variant = AppGlassButtonVariant.prominent,
    this.icon,
    this.tint,
    this.height = 50,
    this.expand = true,
    this.isLoading = false,
    this.fontSize = 15,
    this.borderRadius = 15,
    this.horizontalPadding,
    this.filledDestructive = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppGlassButtonVariant variant;
  final IconData? icon;
  final Color? tint;
  final double height;
  final bool expand;
  final bool isLoading;
  final double fontSize;
  final double borderRadius;
  final double? horizontalPadding;
  final bool filledDestructive;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final effectiveOnPressed = isLoading ? null : onPressed;

    final Color effectiveTint = switch (variant) {
      AppGlassButtonVariant.destructive => tint ?? tokens.danger,
      AppGlassButtonVariant.glass => tint ?? tokens.textPrimary,
      AppGlassButtonVariant.prominent ||
      AppGlassButtonVariant.tinted ||
      AppGlassButtonVariant.plain =>
        tint ?? tokens.primary,
    };

    final OutlinedBorder shape = borderRadius >= GlassThemeTokens.pillRadius
        ? const StadiumBorder()
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          );
    final pad = EdgeInsets.symmetric(
      horizontal: horizontalPadding ?? (expand ? 18 : 14),
    );

    Widget buildLabelContent(Color fgColor) {
      if (isLoading) {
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
            if (icon != null) ...[
              Icon(icon, size: fontSize + 2.0, color: fgColor),
              const SizedBox(width: 7),
            ],
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: AppTheme.resolveTextStyle(
                context,
                TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final Widget button = switch (variant) {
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
      AppGlassButtonVariant.destructive when filledDestructive => FilledButton(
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
            backgroundColor: tint != null
                ? tint!.withValues(alpha: 0.12)
                : tokens.inputFill,
            foregroundColor: effectiveTint,
            padding: pad,
            side: BorderSide(
              color: tint != null
                  ? tint!.withValues(alpha: 0.34)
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

    if (expand) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: button,
      );
    }
    return SizedBox(height: height, child: button);
  }
}

/// Dedicated **Android / Material / Desktop / Web** circular icon button.
class AndroidGlassIconButton extends StatelessWidget {
  const AndroidGlassIconButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 40,
    this.iconSize = 18,
    this.tint,
    this.backgroundColor,
    this.borderColor,
    this.isLoading = false,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? tint;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveTint = tint ?? tokens.textPrimary;
    final effectiveOnPressed = isLoading ? null : onPressed;
    final isEnabled = effectiveOnPressed != null;

    final Widget button = AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: isEnabled || isLoading ? 1.0 : 0.45,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: effectiveOnPressed,
          customBorder: const CircleBorder(),
          child: Ink(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: backgroundColor ?? tokens.inputFill,
              border: Border.all(
                color: borderColor ??
                    (isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : tokens.glassBorderSubtle),
                width: 1.0,
              ),
            ),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: iconSize,
                      height: iconSize,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        color: effectiveTint,
                      ),
                    )
                  : Icon(
                      icon,
                      size: iconSize,
                      color: effectiveTint,
                    ),
            ),
          ),
        ),
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Dedicated **Android / Material / Desktop / Web** selectable pill button.
class AndroidGlassPillButton extends StatefulWidget {
  const AndroidGlassPillButton({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.enabled = true,
    this.icon,
    this.tintColor,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool enabled;
  final IconData? icon;
  final Color? tintColor;
  final bool compact;

  @override
  State<AndroidGlassPillButton> createState() => _AndroidGlassPillButtonState();
}

class _AndroidGlassPillButtonState extends State<AndroidGlassPillButton> {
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
    final accent = widget.tintColor ?? tokens.primary;
    final isEnabled = widget.enabled && widget.onTap != null;

    final fg = widget.selected
        ? Colors.white
        : (widget.tintColor ?? tokens.textPrimary);

    final List<Color> gradientColors;
    if (widget.selected) {
      gradientColors = [
        Color.lerp(accent, Colors.white, 0.14)!,
        accent,
      ];
    } else if (widget.tintColor != null) {
      gradientColors = [
        widget.tintColor!.withValues(alpha: isDark ? 0.20 : 0.14),
        widget.tintColor!.withValues(alpha: isDark ? 0.13 : 0.08),
      ];
    } else {
      gradientColors = isDark
          ? const [Color(0xC8243146), Color(0xB0182234)]
          : const [Color(0xF0FFFFFF), Color(0xD8F1F5F9)];
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: isEnabled ? 1.0 : 0.44,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOutCubic,
        scale: _pressed && isEnabled ? 0.95 : 1.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: isEnabled ? (_) => _setPressed(true) : null,
          onTapUp: isEnabled ? (_) => _setPressed(false) : null,
          onTapCancel: isEnabled ? () => _setPressed(false) : null,
          onTap: isEnabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 11 : 14,
            vertical: widget.compact ? 6.5 : 8.5,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: gradientColors,
            ),
            border: Border.all(
              color: widget.selected
                  ? Colors.white.withValues(alpha: 0.34)
                  : widget.tintColor?.withValues(alpha: 0.35) ??
                      (isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : tokens.glassBorder),
              width: 0.95,
            ),
            boxShadow: [
              BoxShadow(
                color: (widget.selected ? accent : const Color(0xFF0F172A))
                    .withValues(
                  alpha: widget.selected ? 0.24 : (isDark ? 0.24 : 0.06),
                ),
                blurRadius: widget.selected ? 10 : 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: widget.compact ? 13 : 14.5,
                  color: fg,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                widget.label,
                style: AppTheme.resolveTextStyle(
                  context,
                  TextStyle(
                    fontSize: widget.compact ? 12 : 13,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
