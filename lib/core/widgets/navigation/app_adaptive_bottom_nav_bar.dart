import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/platform/ui/android/android_bottom_nav_bar.dart';
import 'package:expense_tracker/core/platform/ui/ios/ios_bottom_nav_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Descriptor for a single bottom navigation tab across both native iOS
/// (`CNSymbol` / SF Symbols) and Android/cross-platform (`IconData`).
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

/// Thin platform facade for the bottom navigation bar:
/// - **iOS 26 / iOS 27+ (`ui/ios/`)**: [IosBottomNavBar] (`CNTabBar`)
/// - **Android / legacy iOS / Desktop / Web (`ui/android/`)**: [AndroidBottomNavBar]
class AppAdaptiveBottomNavBar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    if (PlatformLiquidGlass.isIosNative(context)) {
      return IosBottomNavBar(
        items: items,
        currentIndex: currentIndex,
        onSelect: onSelect,
      );
    }

    return AndroidBottomNavBar(
      items: items,
      currentIndex: currentIndex,
      onSelect: onSelect,
    );
  }
}
