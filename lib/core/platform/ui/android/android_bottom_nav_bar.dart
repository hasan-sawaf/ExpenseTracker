import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/navigation/app_adaptive_bottom_nav_bar.dart'
    show AppBottomNavItem;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated **Android / Material / Desktop / Web** floating frosted glass
/// capsule bottom navigation bar.
///
/// Supports iOS-Liquid-Glass-style **press, hold and slide**: while a finger is
/// down, a glass "lens" follows it left/right across the tabs (with a light
/// haptic tick on each tab). The page only changes when the finger is lifted
/// over a different tab — sliding itself never navigates. Cancelling the touch
/// (or sliding back to the original tab) leaves the current page untouched.
class AndroidBottomNavBar extends StatefulWidget {
  const AndroidBottomNavBar({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    super.key,
  });

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  State<AndroidBottomNavBar> createState() => _AndroidBottomNavBarState();
}

class _AndroidBottomNavBarState extends State<AndroidBottomNavBar> {
  /// Tab currently under the finger (`null` when idle).
  int? _previewIndex;
  bool _slid = false;

  int _indexAt(double dx, double itemWidth, bool isRtl) {
    final n = widget.items.length;
    final raw = (dx / itemWidth).floor().clamp(0, n - 1);
    return isRtl ? n - 1 - raw : raw;
  }

  void _updatePreview(PointerEvent e, double itemWidth, bool isRtl) {
    final next = _indexAt(e.localPosition.dx, itemWidth, isRtl);
    if (next != _previewIndex) {
      if (_previewIndex != null) {
        HapticFeedback.selectionClick();
        _slid = true;
      }
      setState(() => _previewIndex = next);
    }
  }

  void _commit() {
    final target = _previewIndex;
    final slid = _slid;
    _slid = false;
    setState(() => _previewIndex = null);
    // A plain tap always reports (re-tapping the active tab scrolls to top);
    // a slide that ends back on the current tab does nothing.
    if (target != null && (target != widget.currentIndex || !slid)) {
      widget.onSelect(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final n = widget.items.length;
    final isDragging = _previewIndex != null;
    final lensIndex = _previewIndex ?? widget.currentIndex;

    return GlassCard(
      borderRadius: 24,
      enableBlur: true,
      blurSigma: 10,
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / n;
          final lensLeft =
              isRtl ? (n - 1 - lensIndex) * itemWidth : lensIndex * itemWidth;

          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              _slid = false;
              setState(
                () => _previewIndex =
                    _indexAt(e.localPosition.dx, itemWidth, isRtl),
              );
            },
            onPointerMove: (e) => _updatePreview(e, itemWidth, isRtl),
            onPointerUp: (_) => _commit(),
            onPointerCancel: (_) {
              _slid = false;
              setState(() => _previewIndex = null);
            },
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: Duration(milliseconds: isDragging ? 110 : 200),
                  curve: Curves.easeOutCubic,
                  left: lensLeft,
                  top: 0,
                  bottom: 0,
                  width: itemWidth,
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 140),
                    scale: isDragging ? 1.08 : 1.0,
                    child: DecoratedBox(
                      key: const ValueKey('android_nav_lens'),
                      decoration: BoxDecoration(
                        color: tokens.primarySoft,
                        borderRadius: BorderRadius.circular(18),
                        border: isDragging
                            ? Border.all(
                                color: tokens.primary.withValues(alpha: 0.35),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(n, (idx) {
                    final item = widget.items[idx];
                    final highlighted = lensIndex == idx;
                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: widget.currentIndex == idx,
                        label: item.label,
                        onTap: () => widget.onSelect(idx),
                        child: ExcludeSemantics(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 2,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  item.icon,
                                  size: 20,
                                  color: highlighted
                                      ? tokens.primary
                                      : tokens.textMuted,
                                ),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: AppTheme.resolveTextStyle(
                                      context,
                                      TextStyle(
                                        fontSize: 11,
                                        fontWeight: highlighted
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: highlighted
                                            ? tokens.primary
                                            : tokens.textMuted,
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
                  }),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
