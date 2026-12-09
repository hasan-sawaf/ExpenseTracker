import 'dart:math' as math;

import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/navigation/app_adaptive_bottom_nav_bar.dart'
    show AppBottomNavItem;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated **Android / Material / Desktop / Web** floating frosted glass
/// capsule bottom navigation bar.
///
/// Supports smooth iOS-Liquid-Glass-style **press, hold and swipe**: while a
/// finger is down and sliding, the translucent glass lens glides continuously
/// pixel-by-pixel with exponential frame smoothing and cross-fades tab colors
/// instead of jumping between discrete tabs. The active route only changes when
/// the finger is lifted over a different tab (or re-tapped cleanly to scroll
/// to top). Cancelling or sliding back leaves the current page untouched.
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

class _AndroidBottomNavBarState extends State<AndroidBottomNavBar>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;

  /// Repaints ONLY the inner bar stack on each animation frame so the outer
  /// `GlassCard` (`BackdropFilter`) never re-allocates during drags.
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);

  Duration? _lastElapsed;
  bool _initialized = false;
  bool _lastIsRtl = false;

  /// Continuous lens position in **visual** slot units (`0.0 .. n - 1`).
  double _visualSlot = 0.0;
  double _targetSlot = 0.0;

  /// Normalized hold-lift progress (`0.0` at rest -> `1.0` while pressed).
  double _holdProgress = 0.0;

  bool _isHolding = false;
  bool _slid = false;
  double _downDx = 0.0;
  double _grabOffsetInPill = 0.0;
  double _lastPointerDx = 0.0;
  int? _lastHapticLogicalIdx;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _paintTick.dispose();
    super.dispose();
  }

  int _logicalToVisual(int logicalIdx, int n, bool isRtl) {
    final safe = logicalIdx.clamp(0, n - 1);
    return isRtl ? n - 1 - safe : safe;
  }

  int _visualToLogical(int visualIdx, int n, bool isRtl) {
    final safe = visualIdx.clamp(0, n - 1);
    return isRtl ? n - 1 - safe : safe;
  }

  int _logicalIndexAt(double dx, double itemWidth, int n, bool isRtl) {
    final raw = (dx / itemWidth).floor().clamp(0, n - 1);
    return _visualToLogical(raw, n, isRtl);
  }

  double _continuousVisualSlot(double dx, double itemWidth, int n) {
    if (itemWidth <= 0 || n <= 1) return 0.0;
    final traveled = (dx - _downDx).abs();
    // Preserve exact anchor on pixel 1 so initial touch never jumps, then
    // smoothly blend toward centering the lens directly beneath the finger.
    final anchorDecay = (1.0 - traveled / itemWidth).clamp(0.0, 1.0);
    final anchoredCenterDx = dx - (_grabOffsetInPill * anchorDecay);
    return ((anchoredCenterDx - itemWidth * 0.5) / itemWidth)
        .clamp(0.0, (n - 1).toDouble());
  }

  void _ensureTickerRunning() {
    if (!_ticker.isActive) {
      _lastElapsed = null;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    final dt = prev == null
        ? (1.0 / 60.0)
        : ((elapsed - prev).inMicroseconds / 1e6).clamp(0.001, 0.05);

    final targetHold = _isHolding ? 1.0 : 0.0;
    final slotSpeed = _slid ? 26.0 : 18.0;
    const holdSpeed = 22.0;

    final slotAlpha = 1.0 - math.exp(-slotSpeed * dt);
    final holdAlpha = 1.0 - math.exp(-holdSpeed * dt);

    _visualSlot += (_targetSlot - _visualSlot) * slotAlpha;
    _holdProgress += (targetHold - _holdProgress) * holdAlpha;

    final slotDone = (_targetSlot - _visualSlot).abs() < 0.0015;
    final holdDone = (targetHold - _holdProgress).abs() < 0.005;

    if (slotDone) _visualSlot = _targetSlot;
    if (holdDone) _holdProgress = targetHold;

    _paintTick.value++;

    if (slotDone && holdDone && !_isHolding) {
      _ticker.stop();
      _lastElapsed = null;
    }
  }

  @override
  void didUpdateWidget(covariant AndroidBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final n = widget.items.length;
    if (n == 0) return;
    if (!_isHolding && widget.currentIndex != oldWidget.currentIndex) {
      _targetSlot = _logicalToVisual(widget.currentIndex, n, _lastIsRtl)
          .toDouble();
      _ensureTickerRunning();
    }
  }

  void _handlePointerDown(
    PointerDownEvent e,
    double itemWidth,
    int n,
    bool isRtl,
  ) {
    if (itemWidth <= 0 || n == 0) return;
    _isHolding = true;
    _slid = false;
    _downDx = e.localPosition.dx;
    _lastPointerDx = e.localPosition.dx;

    final downVisual = (e.localPosition.dx / itemWidth).floor().clamp(0, n - 1);
    final downCenter = (downVisual + 0.5) * itemWidth;
    _grabOffsetInPill = (e.localPosition.dx - downCenter).clamp(
      -itemWidth * 0.42,
      itemWidth * 0.42,
    );
    _lastHapticLogicalIdx = _visualToLogical(downVisual, n, isRtl);

    // If pressing down on a different tab, glide smoothly toward it.
    _targetSlot = downVisual.toDouble();
    _ensureTickerRunning();
  }

  void _handlePointerMove(
    PointerMoveEvent e,
    double itemWidth,
    int n,
    bool isRtl,
  ) {
    if (!_isHolding || itemWidth <= 0 || n == 0) return;
    _lastPointerDx = e.localPosition.dx;

    if (!_slid && (e.localPosition.dx - _downDx).abs() > 4.0) {
      _slid = true;
    }

    final fingerLogical =
        _logicalIndexAt(e.localPosition.dx, itemWidth, n, isRtl);
    if (fingerLogical != _lastHapticLogicalIdx) {
      if (_lastHapticLogicalIdx != null) {
        HapticFeedback.selectionClick();
        _slid = true;
      }
      _lastHapticLogicalIdx = fingerLogical;
    }

    if (_slid) {
      _targetSlot = _continuousVisualSlot(e.localPosition.dx, itemWidth, n);
      _ensureTickerRunning();
    }
  }

  void _handlePointerUp(
    PointerUpEvent e,
    double itemWidth,
    int n,
    bool isRtl,
  ) {
    if (n == 0) return;
    final targetLogical = _logicalIndexAt(
      itemWidth > 0 ? e.localPosition.dx : _lastPointerDx,
      itemWidth > 0 ? itemWidth : 1.0,
      n,
      isRtl,
    );
    final didSlide = _slid;
    _isHolding = false;
    _slid = false;
    _lastHapticLogicalIdx = null;

    // Report selection on a clean tap (including active tab re-tap -> scroll to
    // top) or when sliding ends on a different tab. Sliding back resets cleanly.
    final shouldCommit = targetLogical != widget.currentIndex || !didSlide;
    final finalLogical = shouldCommit ? targetLogical : widget.currentIndex;
    _targetSlot = _logicalToVisual(finalLogical, n, isRtl).toDouble();
    _ensureTickerRunning();

    if (shouldCommit) {
      widget.onSelect(targetLogical);
    }
  }

  void _handlePointerCancel(int n, bool isRtl) {
    _isHolding = false;
    _slid = false;
    _lastHapticLogicalIdx = null;
    if (n > 0) {
      _targetSlot =
          _logicalToVisual(widget.currentIndex, n, isRtl).toDouble();
      _ensureTickerRunning();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final n = widget.items.length;

    if (n == 0) return const SizedBox.shrink();

    final currentVisual = _logicalToVisual(widget.currentIndex, n, isRtl);
    if (!_initialized) {
      _initialized = true;
      _lastIsRtl = isRtl;
      _visualSlot = currentVisual.toDouble();
      _targetSlot = _visualSlot;
    } else if (_lastIsRtl != isRtl) {
      _lastIsRtl = isRtl;
      _visualSlot = currentVisual.toDouble();
      _targetSlot = _visualSlot;
    }

    return GlassCard(
      borderRadius: 24,
      enableBlur: true,
      blurSigma: 10,
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / n;

          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _handlePointerDown(e, itemWidth, n, isRtl),
            onPointerMove: (e) => _handlePointerMove(e, itemWidth, n, isRtl),
            onPointerUp: (e) => _handlePointerUp(e, itemWidth, n, isRtl),
            onPointerCancel: (_) => _handlePointerCancel(n, isRtl),
            child: ValueListenableBuilder<int>(
              valueListenable: _paintTick,
              builder: (context, _, _) {
                final lensLeft = _visualSlot * itemWidth;
                final lensScale = 1.0 + (0.055 * _holdProgress);
                final pillAlphaBoost = 0.08 * _holdProgress;
                final pillBg = Color.lerp(
                  tokens.primarySoft,
                  tokens.primary.withValues(alpha: isDark ? 0.34 : 0.22),
                  _holdProgress,
                )!
                    .withValues(
                  alpha: (tokens.primarySoft.a + pillAlphaBoost)
                      .clamp(0.0, 0.38),
                );

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: lensLeft,
                      top: 0,
                      bottom: 0,
                      width: itemWidth,
                      child: Transform.scale(
                        scale: lensScale,
                        child: DecoratedBox(
                          key: const ValueKey('android_nav_lens'),
                          decoration: BoxDecoration(
                            color: pillBg,
                            borderRadius: BorderRadius.circular(18),
                            border: _holdProgress > 0.02
                                ? Border.all(
                                    color: tokens.primary.withValues(
                                      alpha: 0.36 * _holdProgress,
                                    ),
                                  )
                                : null,
                            boxShadow: _holdProgress > 0.02
                                ? [
                                    BoxShadow(
                                      color: tokens.primary.withValues(
                                        alpha: 0.16 * _holdProgress,
                                      ),
                                      blurRadius: 10 * _holdProgress,
                                      offset: Offset(0, 2 * _holdProgress),
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(n, (idx) {
                        final item = widget.items[idx];
                        final visualIdx = _logicalToVisual(idx, n, isRtl);
                        final focus = (1.0 - (_visualSlot - visualIdx).abs())
                            .clamp(0.0, 1.0);
                        final color = Color.lerp(
                          tokens.textMuted,
                          tokens.primary,
                          focus,
                        )!;
                        final highlighted = focus >= 0.5;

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
                                      color: color,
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
                                            color: color,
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
                );
              },
            ),
          );
        },
      ),
    );
  }
}
