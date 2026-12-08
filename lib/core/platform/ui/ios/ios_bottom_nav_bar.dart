import 'package:cupertino_native/cupertino_native.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/navigation/app_adaptive_bottom_nav_bar.dart'
    show AppBottomNavItem;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated **iOS 26 / iOS 27 Native Liquid Glass** bottom navigation bar
/// backed by Apple UIKit `CNTabBar` with explicit Arabic RTL ordering and
/// active-tab re-tap support.
class IosBottomNavBar extends StatefulWidget {
  const IosBottomNavBar({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    super.key,
  });

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  State<IosBottomNavBar> createState() => _IosBottomNavBarState();
}

class _IosBottomNavBarState extends State<IosBottomNavBar> {
  static const MethodChannel _nativeChannel = MethodChannel(
    'com.expensetracker/native_tab_bar',
  );

  @override
  void initState() {
    super.initState();
    _nativeChannel.setMethodCallHandler(_handleNativeCall);
  }

  @override
  void dispose() {
    _nativeChannel.setMethodCallHandler(null);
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

    if (displayIdx == currentDisplayIdx) {
      final logicalIdx =
          isRtl ? widget.items.length - 1 - displayIdx : displayIdx;
      widget.onSelect(logicalIdx);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final displayItems = isRtl
        ? widget.items.reversed.toList(growable: false)
        : widget.items;
    final clampedIndex = widget.currentIndex.clamp(
      0,
      widget.items.length - 1,
    );
    final displayIndex =
        isRtl ? widget.items.length - 1 - clampedIndex : clampedIndex;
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
}
