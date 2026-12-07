import 'package:cupertino_native/cupertino_native.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Descriptor for a single bottom navigation tab across both native iOS
/// (`CNSymbol` / SF Symbols) and cross-platform Flutter (`IconData`).
class AppBottomNavItem {
  const AppBottomNavItem({
    required this.label,
    required this.icon,
    required this.sfSymbol,
  });

  final String label;
  final IconData icon;

  /// Base outline SF Symbol name (e.g. `house`, `plus.circle`, `person`).
  /// On iOS, `ExpenseTrackerTabBarSwizzle` automatically pairs `.fill` for
  /// `selectedImage` whenever SF Symbols provides a filled variant.
  final String sfSymbol;
}

/// Adaptive bottom navigation bar:
/// - **iOS 26 / iOS 27+**: Renders the single authentic native UIKit Liquid
///   Glass [CNTabBar] with explicit Arabic RTL ordering & active-tab re-taps.
/// - **Android / legacy iOS (< 26) / Desktop / Tests**: Renders the custom
///   frosted floating Liquid Glass capsule bar.
class AppAdaptiveBottomNavBar extends StatefulWidget {
  const AppAdaptiveBottomNavBar({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    super.key,
  });

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  State<AppAdaptiveBottomNavBar> createState() =>
      _AppAdaptiveBottomNavBarState();
}

class _AppAdaptiveBottomNavBarState extends State<AppAdaptiveBottomNavBar> {
  static const MethodChannel _nativeChannel = MethodChannel(
    'com.expensetracker/native_tab_bar',
  );

  bool _channelAttached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final useNative = PlatformLiquidGlass.isIosNative(context);
    if (useNative && !_channelAttached) {
      _nativeChannel.setMethodCallHandler(_handleNativeCall);
      _channelAttached = true;
    } else if (!useNative && _channelAttached) {
      _nativeChannel.setMethodCallHandler(null);
      _channelAttached = false;
    }
  }

  @override
  void dispose() {
    if (_channelAttached) {
      _nativeChannel.setMethodCallHandler(null);
      _channelAttached = false;
    }
    super.dispose();
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (!mounted || call.method != 'tabTapped') return null;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return null;

    final args = call.arguments as Map?;
    final displayIdx = (args?['index'] as num?)?.toInt();
    if (displayIdx == null ||
        displayIdx < 0 ||
        displayIdx >= widget.items.length) {
      return null;
    }
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final currentDisplayIdx = isRtl
        ? widget.items.length - 1 - widget.currentIndex
        : widget.currentIndex;

    // Only forward active-tab re-taps; tab switches are already delivered by
    // CNTabBar.onTap, preventing any double invocation.
    if (displayIdx == currentDisplayIdx) {
      final logicalIdx = isRtl
          ? widget.items.length - 1 - displayIdx
          : displayIdx;
      widget.onSelect(logicalIdx);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isNativeIos = PlatformLiquidGlass.isIosNative(context);

    if (isNativeIos) {
      final isRtl = Directionality.of(context) == TextDirection.rtl;
      final displayItems = isRtl
          ? widget.items.reversed.toList(growable: false)
          : widget.items;
      final clampedIndex = widget.currentIndex.clamp(
        0,
        widget.items.length - 1,
      );
      final displayIndex = isRtl
          ? widget.items.length - 1 - clampedIndex
          : clampedIndex;
      final bottomInset = MediaQuery.paddingOf(context).bottom;
      final barHeight = AppBottomNavClearance.nativeBarBaseHeight + bottomInset;

      return SizedBox(
        height: barHeight,
        child: CNTabBar(
          key: ValueKey(
            'cn_tab_bar_${isRtl ? 'rtl' : 'ltr'}_${widget.items.length}',
          ),
          height: barHeight,
          shrinkCentered: false,
          currentIndex: displayIndex,
          tint: tokens.primary,
          onTap: (tappedDisplayIdx) {
            final logicalIdx = isRtl
                ? widget.items.length - 1 - tappedDisplayIdx
                : tappedDisplayIdx;
            widget.onSelect(logicalIdx);
          },
          items: [
            for (final item in displayItems)
              CNTabBarItem(
                label: item.label,
                icon: CNSymbol(item.sfSymbol),
              ),
          ],
        ),
      );
    }

    return _CustomFloatingGlassBottomBar(
      items: widget.items,
      currentIndex: widget.currentIndex,
      onSelect: widget.onSelect,
    );
  }
}

class _CustomFloatingGlassBottomBar extends StatelessWidget {
  const _CustomFloatingGlassBottomBar({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;

    return GlassCard(
      borderRadius: 24,
      enableBlur: true,
      blurSigma: 10,
      padding: const EdgeInsets.all(6),
      child: Row(
        children: List.generate(items.length, (idx) {
          final item = items[idx];
          final selected = currentIndex == idx;

          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => onSelect(idx),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                decoration: BoxDecoration(
                  color: selected ? tokens.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item.icon,
                      size: 20,
                      color: selected ? tokens.primary : tokens.textMuted,
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected ? tokens.primary : tokens.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
