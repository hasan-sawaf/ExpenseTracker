import 'package:cupertino_native/cupertino_native.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/platform/ui/android/android_glass_button.dart';
import 'package:expense_tracker/core/platform/ui/ios/ios_glass_button.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic button style variants mapped strictly to dedicated platform UIs:
/// - **iOS (`ui/ios/`)**: Native iOS 26/27 `UIButton.Configuration.glass()` /
///   `.prominentGlass()` & pure-iOS Liquid Glass pill capsules.
/// - **Android / Desktop / Web (`ui/android/`)**: Material 3 buttons.
enum AppGlassButtonVariant {
  prominent,
  glass,
  tinted,
  destructive,
  plain,
}

/// Thin platform facade delegating strictly to [IosGlassButton] on iOS or
/// [AndroidGlassButton] on Android/Desktop/Web — zero mixed platform fallback
/// code paths.
class AppGlassButton extends StatelessWidget {
  const AppGlassButton({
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
    this.borderRadius = 15,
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
  final double borderRadius;
  final double? horizontalPadding;
  final bool filledDestructive;

  @override
  Widget build(BuildContext context) {
    if (PlatformLiquidGlass.isIos(context)) {
      return IosGlassButton(
        label: label,
        onPressed: onPressed,
        variant: variant,
        icon: icon,
        sfSymbol: sfSymbol,
        tint: tint,
        height: height,
        expand: expand,
        isLoading: isLoading,
        fontSize: fontSize,
        horizontalPadding: horizontalPadding,
        filledDestructive: filledDestructive,
      );
    }

    return AndroidGlassButton(
      label: label,
      onPressed: onPressed,
      variant: variant,
      icon: icon,
      tint: tint,
      height: height,
      expand: expand,
      isLoading: isLoading,
      fontSize: fontSize,
      borderRadius: borderRadius,
      horizontalPadding: horizontalPadding,
      filledDestructive: filledDestructive,
    );
  }
}

/// Thin platform facade for circular icon buttons delegating strictly to
/// [IosGlassIconButton] on iOS or [AndroidGlassIconButton] on Android/Desktop/Web.
class AppGlassIconButton extends StatelessWidget {
  const AppGlassIconButton({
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
  Widget build(BuildContext context) {
    if (PlatformLiquidGlass.isIos(context)) {
      return IosGlassIconButton(
        icon: icon,
        sfSymbol: sfSymbol,
        onPressed: onPressed,
        tooltip: tooltip,
        size: size,
        iconSize: iconSize,
        tint: tint,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        style: style,
        isLoading: isLoading,
      );
    }

    return AndroidGlassIconButton(
      icon: icon,
      onPressed: onPressed,
      tooltip: tooltip,
      size: size,
      iconSize: iconSize,
      tint: tint,
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      isLoading: isLoading,
    );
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
