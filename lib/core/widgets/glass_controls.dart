import 'dart:ui';

import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a sleek frosted Liquid Glass floating pill toast in the standard
/// bottom SnackBar placement (clearing the floating bottom navigation bar).
void showAppToast(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final tokens = context.glass;
  final accent = isError ? tokens.danger : tokens.income;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      duration: const Duration(milliseconds: 2600),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 88),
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

/// Silky Apple Liquid Glass sliding-thumb segmented switch
/// (`USD / SYP`, `Daily / 6-Month`, `Expenses / Income`, etc.).
///
/// Uses a single continuous sliding pill thumb (`AnimatedAlign` + equal-width
/// slots) so switching tabs never flickers shadows, double-lights segments, or
/// jumps horizontally when adjacent header titles change length.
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

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = segments.length;
    if (count == 0) return const SizedBox.shrink();

    var selectedIdx = segments.indexWhere((s) => s.value == selected);
    if (selectedIdx < 0) selectedIdx = 0;

    final activeSeg = segments[selectedIdx];
    final effectiveAccent = activeSeg.activeColor ?? selectedColor;
    final thumbBg = effectiveAccent ??
        (isDark ? const Color(0xFF334155) : Colors.white);
    final activeFg = effectiveAccent != null
        ? Colors.white
        : (isDark ? const Color(0xFFF8FAFC) : tokens.textPrimary);

    final trackHeight = compact ? 36.0 : 42.0;
    final fontSize = compact ? 12.0 : 13.0;
    final alignX = count <= 1 ? 0.0 : -1.0 + (2.0 * selectedIdx / (count - 1));

    final control = Container(
      height: trackHeight,
      width: expand ? double.infinity : (width ?? count * 84.0),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.inputFill,
        borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
        border: Border.all(color: tokens.glassBorderSubtle),
      ),
      child: Stack(
        children: [
          // 1. Single continuous gliding pill thumb (zero shadow snap / flicker)
          AnimatedAlign(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional(alignX, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / count,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: thumbBg,
                  borderRadius:
                      BorderRadius.circular(GlassThemeTokens.pillRadius),
                  border: Border.all(
                    color: effectiveAccent != null
                        ? Colors.white.withValues(alpha: 0.22)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : const Color(0x140F172A)),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (effectiveAccent ?? const Color(0xFF0F172A))
                          .withValues(
                        alpha: effectiveAccent != null
                            ? 0.26
                            : (isDark ? 0.35 : 0.10),
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Equal-width tap targets with smooth color crossfade
          Row(
            children: List.generate(count, (idx) {
              final seg = segments[idx];
              final isSelected = idx == selectedIdx;
              final fgColor = isSelected ? activeFg : tokens.textMuted;

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (!isSelected) onChanged(seg.value);
                  },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (seg.icon != null) ...[
                              Icon(
                                seg.icon,
                                size: compact ? 13 : 14.5,
                                color: fgColor,
                              ),
                              const SizedBox(width: 5),
                            ],
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOut,
                              style: TextStyle(
                                fontFamily: DefaultTextStyle.of(context)
                                    .style
                                    .fontFamily,
                                fontSize: fontSize,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: fgColor,
                              ),
                              child: Text(
                                seg.label,
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );

    if (directionLocked) {
      return Directionality(
        textDirection: TextDirection.ltr,
        child: control,
      );
    }
    return control;
  }
}

class GlassSegment<T> {
  const GlassSegment({
    required this.value,
    required this.label,
    this.icon,
    this.activeColor,
  });

  final T value;
  final String label;
  final IconData? icon;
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

/// Selectable filter/quick-action pill button mirroring `.pill-btn`.
class GlassPillButton extends StatelessWidget {
  const GlassPillButton({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.icon,
    this.tintColor,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final IconData? icon;
  final Color? tintColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final bg = selected
        ? (tintColor ?? tokens.primary)
        : tintColor != null
            ? tintColor!.withValues(alpha: 0.14)
            : tokens.glassSoft;
    final fg = selected
        ? Colors.white
        : tintColor ?? tokens.textMuted;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 13,
            vertical: compact ? 5 : 7,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
            border: Border.all(
              color: selected
                  ? Colors.white.withValues(alpha: 0.35)
                  : tintColor?.withValues(alpha: 0.35) ?? tokens.glassBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 13 : 14, color: fg),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: compact ? 11.5 : 12.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
