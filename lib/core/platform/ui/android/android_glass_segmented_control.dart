import 'dart:ui';

import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart'
    show GlassSegment;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated **Android / Material / Desktop / Web** 120 FPS interactive
/// drag-and-slide segmented control.
///
/// Strictly isolated from iOS UIKit / `UiKitView` code.
class AndroidGlassSegmentedControl<T> extends StatefulWidget {
  const AndroidGlassSegmentedControl({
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
  State<AndroidGlassSegmentedControl<T>> createState() =>
      _AndroidGlassSegmentedControlState<T>();
}

class _AndroidGlassSegmentedControlState<T>
    extends State<AndroidGlassSegmentedControl<T>> {
  double? _dragVisualSlot;
  bool _isHolding = false;
  int? _lastHapticLogicalIdx;

  int get _selectedLogicalIndex {
    final idx = widget.segments.indexWhere((s) => s.value == widget.selected);
    return idx < 0 ? 0 : idx;
  }

  int _logicalToVisual(int logicalIdx, int count, bool effectiveRtl) =>
      effectiveRtl ? (count - 1 - logicalIdx) : logicalIdx;

  int _visualToLogical(int visualIdx, int count, bool effectiveRtl) =>
      effectiveRtl ? (count - 1 - visualIdx) : visualIdx;

  double _slotFromLocalDx(double dx, double innerWidth, int count) {
    if (count <= 1 || innerWidth <= 0) return 0.0;
    final slotWidth = innerWidth / count;
    return ((dx - slotWidth * 0.5) / slotWidth).clamp(
      0.0,
      (count - 1).toDouble(),
    );
  }

  void _updateDrag(double dx, double innerWidth, int count, bool effectiveRtl) {
    final nextSlot = _slotFromLocalDx(dx, innerWidth, count);
    final nearestVisual = nextSlot.round().clamp(0, count - 1);
    final nearestLogical = _visualToLogical(nearestVisual, count, effectiveRtl);

    if (_lastHapticLogicalIdx != nearestLogical) {
      _lastHapticLogicalIdx = nearestLogical;
      HapticFeedback.selectionClick();
    }

    setState(() {
      _isHolding = true;
      _dragVisualSlot = nextSlot;
    });
  }

  void _commitDrag(int count, bool effectiveRtl) {
    final slot = _dragVisualSlot;
    setState(() {
      _dragVisualSlot = null;
      _isHolding = false;
      _lastHapticLogicalIdx = null;
    });
    if (slot == null || count == 0) return;

    final targetVisual = slot.round().clamp(0, count - 1);
    final targetLogical = _visualToLogical(targetVisual, count, effectiveRtl);
    final targetVal = widget.segments[targetLogical].value;
    if (targetVal != widget.selected) {
      widget.onChanged(targetVal);
    }
  }

  void _cancelDrag() {
    if (_dragVisualSlot != null || _isHolding) {
      setState(() {
        _dragVisualSlot = null;
        _isHolding = false;
        _lastHapticLogicalIdx = null;
      });
    }
  }

  void _handleTap(int targetLogical) {
    if (targetLogical < 0 || targetLogical >= widget.segments.length) return;
    final targetVal = widget.segments[targetLogical].value;
    if (targetVal != widget.selected) {
      HapticFeedback.selectionClick();
      widget.onChanged(targetVal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = widget.segments.length;
    if (count == 0) return const SizedBox.shrink();

    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final effectiveRtl = !widget.directionLocked && isRtl;

    final selectedLogicalIdx = _selectedLogicalIndex;
    final selectedVisualIdx = _logicalToVisual(
      selectedLogicalIdx,
      count,
      effectiveRtl,
    );

    final visualSlot = _dragVisualSlot ?? selectedVisualIdx.toDouble();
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
    final isDragging = _dragVisualSlot != null;

    final alignX = count <= 1 ? 0.0 : -1.0 + (2.0 * visualSlot / (count - 1));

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

    final pillRadius = BorderRadius.circular(GlassThemeTokens.pillRadius);
    final trackDecoration = widget.frostedGlassBackground
        ? BoxDecoration(
            borderRadius: pillRadius,
            border: Border.all(color: tokens.glassBorder),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [tokens.glassGradientStart, tokens.glassGradientEnd],
            ),
          )
        : BoxDecoration(
            color: isDark
                ? const Color(0xB8141E30)
                : const Color(0xB8E2E8F0).withValues(alpha: 0.62),
            borderRadius: pillRadius,
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.white.withValues(alpha: 0.85),
              width: 0.9,
            ),
          );

    final Widget trackInner = Container(
      height: trackHeight,
      width: widget.expand ? double.infinity : (widget.width ?? count * 84.0),
      padding: const EdgeInsets.all(3),
      decoration: trackDecoration,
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
                                  style: AppTheme.resolveTextStyle(
                                    context,
                                    TextStyle(
                                      fontSize: fontSize,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: fgColor,
                                    ),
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

    final Widget track = widget.frostedGlassBackground
        ? RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: pillRadius,
                boxShadow: [
                  BoxShadow(
                    color: tokens.shadowColor,
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: pillRadius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: trackInner,
                ),
              ),
            ),
          )
        : trackInner;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: track,
    );
  }
}
