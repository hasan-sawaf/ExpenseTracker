import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a floating Liquid Glass pill SnackBar matching `toast-success` / `toast-error`.
void showAppToast(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
      ),
      backgroundColor: isError
          ? const Color(0xEBDC2626)
          : const Color(0xEB059669),
      duration: const Duration(seconds: 3),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 86),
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
                AnimatedAlign(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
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

/// Liquid Glass segmented tab selector (`Daily / 6-Month`, `Expenses / Income`, `USD / SYP`).
class GlassSegmentedControl<T> extends StatelessWidget {
  const GlassSegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = false,
    super.key,
  });

  final List<GlassSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final children = segments.map((seg) {
      final isSelected = seg.value == selected;
      final activeBg = seg.activeColor ??
          (isDark ? const Color(0xEB334155) : Colors.white);
      final activeFg = seg.activeColor != null
          ? Colors.white
          : (isDark ? const Color(0xFFF8FAFC) : tokens.textPrimary);

      final pill = GestureDetector(
        onTap: () => onChanged(seg.value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: (seg.activeColor ?? const Color(0xFF0F172A))
                          .withValues(alpha: seg.activeColor != null ? 0.25 : 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (seg.icon != null) ...[
                Icon(
                  seg.icon,
                  size: 14,
                  color: isSelected ? activeFg : tokens.textMuted,
                ),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  seg.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? activeFg : tokens.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      return expand ? Expanded(child: pill) : pill;
    }).toList();

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.glassSoft,
        borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: children,
      ),
    );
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

/// Colored square category icon badge mirroring `.cat-icon-pill`.
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    required this.category,
    this.size = 28,
    this.iconSize = 15,
    super.key,
  });

  final TransactionCategory category;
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
