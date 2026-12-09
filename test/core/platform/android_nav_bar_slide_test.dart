import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/platform/ui/android/android_bottom_nav_bar.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/widgets/navigation/app_adaptive_bottom_nav_bar.dart'
    show AppBottomNavItem;
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

const _items = [
  AppBottomNavItem(label: 'One', icon: LucideIcons.house, sfSymbol: 'house'),
  AppBottomNavItem(label: 'Two', icon: LucideIcons.circlePlus, sfSymbol: 'plus'),
  AppBottomNavItem(label: 'Three', icon: LucideIcons.userRound, sfSymbol: 'person'),
];

void main() {
  tearDown(() => PlatformLiquidGlass.isIosNativeOverride = null);

  testWidgets(
      'hold & slide glides lens continuously across intermediate positions without jumping; release commits',
      (tester) async {
    final selected = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light().copyWith(platform: TargetPlatform.android),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: AndroidBottomNavBar(
                items: _items,
                currentIndex: 0,
                onSelect: selected.add,
              ),
            ),
          ),
        ),
      ),
    );

    final lens = find.byKey(const ValueKey('android_nav_lens'));
    final startX = tester.getCenter(lens).dx;
    final oneC = tester.getCenter(find.text('One'));
    final twoC = tester.getCenter(find.text('Two'));
    final threeC = tester.getCenter(find.text('Three'));

    final g = await tester.startGesture(oneC);
    await tester.pump();

    // Slide smoothly halfway between One and Two -> lens must occupy continuous
    // intermediate coordinates rather than snapping strictly to Tab 0 or Tab 1.
    final halfwayOneToTwo = Offset((oneC.dx + twoC.dx) * 0.5, oneC.dy);
    await g.moveTo(halfwayOneToTwo);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    final midX = tester.getCenter(lens).dx;
    expect(midX, greaterThan(startX + 15));
    expect(midX, lessThan(twoC.dx - 15));
    expect(selected, isEmpty);

    // Continue sliding to Three -> lens follows without navigating.
    await g.moveTo(threeC);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(tester.getCenter(lens).dx, greaterThan(twoC.dx + 40));
    expect(selected, isEmpty);

    await g.up();
    await tester.pumpAndSettle();
    expect(selected, [2]);

    // Cancelled touch leaves page untouched.
    final g2 = await tester.startGesture(oneC);
    await g2.moveTo(threeC);
    await tester.pump(const Duration(milliseconds: 16));
    await g2.cancel();
    await tester.pumpAndSettle();
    expect(selected, [2]);

    // Plain tap still works.
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(selected, [2, 1]);
  });
}
