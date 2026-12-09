import 'dart:ui';

import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/platform/ui/android/android_glass_button.dart';
import 'package:expense_tracker/core/platform/ui/android/android_glass_segmented_control.dart';
import 'package:expense_tracker/core/platform/ui/ios/ios_glass_button.dart';
import 'package:expense_tracker/core/platform/ui/ios/ios_glass_segmented_control.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a sleek frosted Liquid Glass floating pill toast in the standard
/// bottom SnackBar placement (clearing the bottom navigation bar).
void showAppToast(
  BuildContext context,
  String message, {
  bool isError = false,
  ScaffoldMessengerState? messenger,
}) {
  final targetMessenger = messenger ?? ScaffoldMessenger.maybeOf(context);
  if (targetMessenger == null) return;
  final tokens = context.glass;
  final accent = isError ? tokens.danger : tokens.income;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  targetMessenger.hideCurrentSnackBar();
  targetMessenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      duration: const Duration(milliseconds: 2600),
      margin: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        AppBottomNavClearance.snackBarBottomMargin(context),
      ),
      content: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? const [Color(0xEB1E293B), Color(0xDE0F172A)]
                        : const [Color(0xF5FFFFFF), Color(0xE8F8FAFC)],
                  ),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.35),
                    width: 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.shadowColor.withValues(
                        alpha: isDark ? 0.55 : 0.14,
                      ),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isError
                            ? LucideIcons.circleAlert
                            : LucideIcons.check,
                        size: 14,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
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

/// Sliding Sun <-> Moon glass pill toggle mirroring `.theme-toggle-btn`.
class AnimatedThemeToggle extends StatelessWidget {
  const AnimatedThemeToggle({
    required this.isDark,
    required this.onToggle,
    required this.tooltip,
    super.key,
  });

  final bool isDark;
  final VoidCallback onToggle;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    return Tooltip(
      message: tooltip,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GestureDetector(
          onTap: onToggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            width: 62,
            height: 34,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
              color: isDark
                  ? const Color(0xC21E293B)
                  : const Color(0x94FFFFFF),
              border: Border.all(color: tokens.glassBorder),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 5),
                      child: Icon(
                        LucideIcons.sun,
                        size: 13,
                        color: tokens.textMuted.withValues(alpha: 0.65),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: Icon(
                        LucideIcons.moon,
                        size: 13,
                        color: tokens.textMuted.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
                AnimatedAlign(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  alignment:
                      isDark ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? const [Color(0xFF3B82F6), Color(0xFF1D4ED8)]
                            : const [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? const Color(0x732563EB)
                              : const Color(0x2E0F172A),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      isDark ? LucideIcons.moon : LucideIcons.sun,
                      size: 14,
                      color: isDark ? Colors.white : const Color(0xFFF59E0B),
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

/// Sliding EN <-> ع glass pill toggle mirroring `.lang-toggle-btn`.
class AnimatedLangToggle extends StatelessWidget {
  const AnimatedLangToggle({
    required this.isArabic,
    required this.onToggle,
    required this.tooltip,
    super.key,
  });

  final bool isArabic;
  final VoidCallback onToggle;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: tooltip,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GestureDetector(
          onTap: onToggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            width: 64,
            height: 34,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
              color: isDark
                  ? const Color(0xC21E293B)
                  : const Color(0x94FFFFFF),
              border: Border.all(color: tokens.glassBorder),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        'EN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textMuted.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: Text(
                        'ع',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: tokens.textMuted.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment:
                      isArabic ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    width: 28,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? const [Color(0xFF3B82F6), Color(0xFF1D4ED8)]
                            : const [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? const Color(0x732563EB)
                              : const Color(0x290F172A),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      isArabic ? 'ع' : 'EN',
                      style: TextStyle(
                        fontSize: isArabic ? 12 : 10.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : tokens.primary,
                      ),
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

/// Interactive 120 FPS iOS 26/27+ Liquid Glass sliding-lens segmented control
/// (`USD / SYP`, `Expense / Income`, `Daily / 6-Month`, `Expenses / Income`,
/// `All / Available / Completed`, `Light / Dark`, `English / العربية`, etc.).
///
/// Features:
/// - **Tap OR smooth drag-and-hold-and-move** across segments at 120 FPS.
/// - **Liquid Glass lens droplet** that subtly lifts & illuminates its specular
///   rim while pressed/dragged, then spring-snaps cleanly into place on release.
/// - **Haptic selection clicks** (`HapticFeedback.selectionClick()`) on every
///   segment transition while tapping or sliding.
/// - **Zero `UiKitView` PlatformView glitches**: no lag, no mid-screen overlay
///   cut lines, and instant smooth switching on `AddEntryPage` and modal sheets.
class GlassSegmentedControl<T> extends StatelessWidget {
  const GlassSegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = false,
    this.compact = false,
    this.width,
    this.selectedColor,
    this.directionLocked = false,
    this.frostedGlassBackground = false,
    super.key,
  });

  final List<GlassSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expand;
  final bool compact;
  final double? width;
  final Color? selectedColor;
  final bool directionLocked;
  final bool frostedGlassBackground;

  @override
  Widget build(BuildContext context) {
    if (PlatformLiquidGlass.isIosNative(context)) {
      return IosGlassSegmentedControl<T>(
        segments: segments,
        selected: selected,
        onChanged: onChanged,
        expand: expand,
        compact: compact,
        width: width,
        selectedColor: selectedColor,
        directionLocked: directionLocked,
      );
    }

    return AndroidGlassSegmentedControl<T>(
      segments: segments,
      selected: selected,
      onChanged: onChanged,
      expand: expand,
      compact: compact,
      width: width,
      selectedColor: selectedColor,
      directionLocked: directionLocked,
      frostedGlassBackground: frostedGlassBackground,
    );
  }
}

class GlassSegment<T> {
  const GlassSegment({
    required this.value,
    required this.label,
    this.icon,
    this.sfSymbol,
    this.activeColor,
  });

  final T value;
  final String label;
  final IconData? icon;
  final String? sfSymbol;
  final Color? activeColor;
}

/// Colored square icon badge for income categories or expenses (`category == null`).
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    required this.category,
    this.size = 28,
    this.iconSize = 15,
    super.key,
  });

  final TransactionCategory? category;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyles.of(category);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: style.pillBackground,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(
        style.icon,
        size: iconSize,
        color: isDark ? style.color : style.pillForeground,
      ),
    );
  }
}

/// Category pill chip with colored icon + label mirroring `.category-badge`.
class CategoryPillChip extends StatelessWidget {
  const CategoryPillChip({
    required this.category,
    required this.label,
    super.key,
  });

  final TransactionCategory category;
  final String label;

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyles.of(category);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? style.color : style.pillForeground;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: style.pillBackground,
        borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
        border: Border.all(color: style.color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Thin platform facade for selectable filter/quick-action pill buttons:
/// - **iOS (`ui/ios/`)**: [IosGlassPillButton] (native iOS 26/27 Liquid Glass)
/// - **Android / Desktop / Web (`ui/android/`)**: [AndroidGlassPillButton]
class GlassPillButton extends StatelessWidget {
  const GlassPillButton({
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
    if (PlatformLiquidGlass.isIos(context)) {
      return IosGlassPillButton(
        label: label,
        onTap: onTap,
        selected: selected,
        enabled: enabled,
        icon: icon,
        sfSymbol: sfSymbol,
        tintColor: tintColor,
        compact: compact,
      );
    }

    return AndroidGlassPillButton(
      label: label,
      onTap: onTap,
      selected: selected,
      enabled: enabled,
      icon: icon,
      tintColor: tintColor,
      compact: compact,
    );
  }
}
