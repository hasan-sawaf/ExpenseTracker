import 'dart:ui';

import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/native_liquid_glass_controls.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a sleek frosted Liquid Glass floating pill toast in the standard
/// bottom SnackBar placement (clearing the bottom navigation bar).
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
class GlassSegmentedControl<T> extends StatefulWidget {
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
  State<GlassSegmentedControl<T>> createState() =>
      _GlassSegmentedControlState<T>();
}

class _GlassSegmentedControlState<T> extends State<GlassSegmentedControl<T>> {
  /// Continuous visual thumb position in `0.0 .. (count - 1).toDouble()` while
  /// the user is actively holding & dragging horizontally (`null` when resting).
  double? _dragVisualSlot;
  int? _lastHapticLogicalIdx;
  bool _isHolding = false;

  int get _selectedLogicalIndex {
    final idx = widget.segments.indexWhere((s) => s.value == widget.selected);
    return idx < 0 ? 0 : idx;
  }

  int _visualToLogical(int visualIdx, int count, bool isRtl) {
    if (isRtl) return (count - 1 - visualIdx).clamp(0, count - 1);
    return visualIdx.clamp(0, count - 1);
  }

  int _logicalToVisual(int logicalIdx, int count, bool isRtl) {
    if (isRtl) return (count - 1 - logicalIdx).clamp(0, count - 1);
    return logicalIdx.clamp(0, count - 1);
  }

  double _localDxToVisualSlot(double dx, double innerWidth, int count) {
    if (count <= 1 || innerWidth <= 0) return 0.0;
    final slotWidth = innerWidth / count;
    return ((dx / slotWidth) - 0.5).clamp(0.0, (count - 1).toDouble());
  }

  void _updateDrag(
    double localDx,
    double innerWidth,
    int count,
    bool isRtl,
  ) {
    final visualSlot = _localDxToVisualSlot(localDx, innerWidth, count);
    final nearestVisual = visualSlot.round().clamp(0, count - 1);
    final nearestLogical = _visualToLogical(nearestVisual, count, isRtl);

    if (_lastHapticLogicalIdx != nearestLogical) {
      _lastHapticLogicalIdx = nearestLogical;
      HapticFeedback.selectionClick();
    }

    setState(() {
      _isHolding = true;
      _dragVisualSlot = visualSlot;
    });
  }

  void _commitDrag(int count, bool isRtl) {
    final slot = _dragVisualSlot;
    setState(() {
      _isHolding = false;
      _dragVisualSlot = null;
      _lastHapticLogicalIdx = null;
    });
    if (slot == null) return;
    final targetVisual = slot.round().clamp(0, count - 1);
    final targetLogical = _visualToLogical(targetVisual, count, isRtl);
    if (targetLogical != _selectedLogicalIndex) {
      widget.onChanged(widget.segments[targetLogical].value);
    }
  }

  void _cancelDrag() {
    if (_dragVisualSlot != null || _isHolding) {
      setState(() {
        _isHolding = false;
        _dragVisualSlot = null;
        _lastHapticLogicalIdx = null;
      });
    }
  }

  void _handleTap(int logicalIdx) {
    if (logicalIdx != _selectedLogicalIndex) {
      HapticFeedback.selectionClick();
      widget.onChanged(widget.segments[logicalIdx].value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = widget.segments.length;
    if (count == 0) return const SizedBox.shrink();

    final effectiveRtl = !widget.directionLocked &&
        Directionality.of(context) == TextDirection.rtl;

    final selectedLogicalIdx = _selectedLogicalIndex;
    final restingVisualSlot =
        _logicalToVisual(selectedLogicalIdx, count, effectiveRtl).toDouble();
    final visualSlot = _dragVisualSlot ?? restingVisualSlot;
    final activeVisualIdx = visualSlot.round().clamp(0, count - 1);
    final activeLogicalIdx = _visualToLogical(
      activeVisualIdx,
      count,
      effectiveRtl,
    );

    final activeSeg = widget.segments[activeLogicalIdx];
    final effectiveAccent = activeSeg.activeColor ?? widget.selectedColor;
    final isAccentFilled = effectiveAccent != null;

    final activeFg = isAccentFilled
        ? Colors.white
        : (isDark ? const Color(0xFFF8FAFC) : tokens.textPrimary);

    final trackHeight = widget.compact ? 36.0 : 42.0;
    final fontSize = widget.compact ? 12.5 : 13.5;

    // Authentic native Apple iOS 26 / iOS 27 Liquid Glass segmented switch
    // (UIGlassEffect track + settled pill + crystal-clear interactive drag lens)
    // matching UITabBar's smooth hold-and-swipe physics and smooth color crossfade.
    if (NativeGlassScope.canUseNative(context)) {
      final nativeTint = widget.segments[selectedLogicalIdx].activeColor ??
          widget.selectedColor;
      final segmentTints = [
        for (final seg in widget.segments)
          seg.activeColor ?? widget.selectedColor,
      ];
      final sfSymbols = [
        for (final seg in widget.segments)
          seg.sfSymbol ?? defaultSfSymbolForIcon(seg.icon),
      ];
      return SizedBox(
        height: trackHeight,
        width: widget.expand
            ? double.infinity
            : (widget.width ?? count * 84.0),
        child: NativeLiquidGlassSegmentedControl(
          labels: [for (final seg in widget.segments) seg.label],
          sfSymbols: sfSymbols,
          segmentTints: segmentTints,
          selectedIndex: selectedLogicalIdx,
          height: trackHeight,
          fontSize: fontSize,
          directionLocked: widget.directionLocked,
          tint: nativeTint,
          onValueChanged: (idx) {
            if (idx >= 0 && idx < count && idx != selectedLogicalIdx) {
              widget.onChanged(widget.segments[idx].value);
            }
          },
        ),
      );
    }

    final isDragging = _dragVisualSlot != null;

    // Alignment X in physical LTR coordinates (-1.0 left .. +1.0 right)
    final alignX =
        count <= 1 ? 0.0 : -1.0 + (2.0 * visualSlot / (count - 1));

    final List<Color> thumbColors;
    if (isAccentFilled) {
      thumbColors = [
        Color.lerp(effectiveAccent, Colors.white, _isHolding ? 0.22 : 0.14)!,
        effectiveAccent,
        Color.lerp(effectiveAccent, Colors.black, 0.05)!,
      ];
    } else if (isDark) {
      thumbColors = _isHolding
          ? const [Color(0xFF475569), Color(0xFF334155)]
          : const [Color(0xFF3E4C63), Color(0xFF2B384C)];
    } else {
      thumbColors = _isHolding
          ? const [Color(0xFFFFFFFF), Color(0xFFF1F5F9)]
          : const [Color(0xFFFFFFFF), Color(0xFFF8FAFC)];
    }

    final Widget track = Container(
      height: trackHeight,
      width: widget.expand ? double.infinity : (widget.width ?? count * 84.0),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xB8141E30)
            : const Color(0xB8E2E8F0).withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.85),
          width: 0.9,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final innerWidth = constraints.maxWidth;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragDown: (details) {
              _lastHapticLogicalIdx = selectedLogicalIdx;
              setState(() => _isHolding = true);
            },
            onHorizontalDragStart: (details) => _updateDrag(
              details.localPosition.dx,
              innerWidth,
              count,
              effectiveRtl,
            ),
            onHorizontalDragUpdate: (details) => _updateDrag(
              details.localPosition.dx,
              innerWidth,
              count,
              effectiveRtl,
            ),
            onHorizontalDragEnd: (_) => _commitDrag(count, effectiveRtl),
            onHorizontalDragCancel: _cancelDrag,
            onLongPressStart: (details) => _updateDrag(
              details.localPosition.dx,
              innerWidth,
              count,
              effectiveRtl,
            ),
            onLongPressMoveUpdate: (details) => _updateDrag(
              details.localPosition.dx,
              innerWidth,
              count,
              effectiveRtl,
            ),
            onLongPressEnd: (_) => _commitDrag(count, effectiveRtl),
            onTapUp: (details) {
              if (_dragVisualSlot != null) {
                _commitDrag(count, effectiveRtl);
                return;
              }
              final slotWidth = innerWidth / count;
              final tappedVisual =
                  (details.localPosition.dx / slotWidth).floor().clamp(
                        0,
                        count - 1,
                      );
              final tappedLogical =
                  _visualToLogical(tappedVisual, count, effectiveRtl);
              if (_isHolding) {
                setState(() => _isHolding = false);
              }
              _handleTap(tappedLogical);
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 1. Liquid Glass sliding droplet lens (1:1 finger tracking
                //    when dragged, silky spring glide when tapped)
                AnimatedAlign(
                  duration: isDragging
                      ? Duration.zero
                      : const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment(alignX, 0),
                  child: FractionallySizedBox(
                    widthFactor: 1 / count,
                    heightFactor: 1,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 130),
                      curve: Curves.easeOutCubic,
                      scale: _isHolding ? 1.04 : 1.0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 170),
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: thumbColors,
                          ),
                          borderRadius: BorderRadius.circular(
                            GlassThemeTokens.pillRadius,
                          ),
                          border: Border.all(
                            color: isAccentFilled
                                ? Colors.white.withValues(
                                    alpha: _isHolding ? 0.45 : 0.28,
                                  )
                                : isDark
                                    ? Colors.white.withValues(
                                        alpha: _isHolding ? 0.26 : 0.16,
                                      )
                                    : Colors.white.withValues(alpha: 0.95),
                            width: _isHolding ? 1.15 : 0.85,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (effectiveAccent ?? const Color(0xFF0F172A))
                                      .withValues(
                                alpha: isAccentFilled
                                    ? (_isHolding ? 0.34 : 0.24)
                                    : (isDark ? 0.40 : 0.12),
                              ),
                              blurRadius: _isHolding ? 13 : 8,
                              offset: Offset(0, _isHolding ? 3 : 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // 2. Crisp equal-width labels (rendered in physical visual order)
                Row(
                  children: List.generate(count, (visualIdx) {
                    final logicalIdx = _visualToLogical(
                      visualIdx,
                      count,
                      effectiveRtl,
                    );
                    final seg = widget.segments[logicalIdx];
                    final isSelected = logicalIdx == activeLogicalIdx;
                    final fgColor = isSelected ? activeFg : tokens.textMuted;

                    return Expanded(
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
                                    size: widget.compact ? 13 : 14.5,
                                    color: fgColor,
                                  ),
                                  const SizedBox(width: 5),
                                ],
                                AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 140),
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
                    );
                  }),
                ),
              ],
            ),
          );
        },
      ),
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: track,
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

/// Selectable Liquid Glass filter/quick-action pill button.
///
/// Renders authentic Apple native iOS 26/27 Liquid Glass `UIButton` capsules
/// (`.glass()` / `.prominentGlass()`) when native glass is active on iOS, and
/// crisp 120 FPS pure-Flutter pills on Android, Desktop, and legacy iOS.
class GlassPillButton extends StatefulWidget {
  const GlassPillButton({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.icon,
    this.sfSymbol,
    this.tintColor,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final IconData? icon;
  final String? sfSymbol;
  final Color? tintColor;
  final bool compact;

  @override
  State<GlassPillButton> createState() => _GlassPillButtonState();
}

class _GlassPillButtonState extends State<GlassPillButton> {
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
    final accent = widget.tintColor ?? tokens.primary;

    if (NativeGlassScope.canUseNative(context)) {
      final variant = widget.selected
          ? AppGlassButtonVariant.prominent
          : (widget.tintColor != null
              ? AppGlassButtonVariant.tinted
              : AppGlassButtonVariant.glass);
      return AppGlassButton(
        label: widget.label,
        icon: widget.icon,
        sfSymbol: widget.sfSymbol,
        variant: variant,
        tint: widget.selected ? accent : widget.tintColor,
        height: widget.compact ? 36.0 : 40.0,
        expand: false,
        fontSize: widget.compact ? 12.5 : 13.5,
        horizontalPadding: widget.compact ? 12.0 : 14.0,
        borderRadius: GlassThemeTokens.pillRadius,
        onPressed: widget.onTap,
      );
    }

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

    return AnimatedScale(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOutCubic,
      scale: _pressed ? 0.95 : 1.0,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: () {
          if (isIos) HapticFeedback.selectionClick();
          widget.onTap();
        },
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
            boxShadow: widget.selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: isDark ? 0.34 : 0.24),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: widget.compact ? 13 : 14,
                  color: fg,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                widget.label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: widget.compact ? 12 : 13,
                  fontWeight:
                      widget.selected ? FontWeight.w700 : FontWeight.w600,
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
