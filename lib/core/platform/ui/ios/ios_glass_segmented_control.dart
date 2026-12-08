import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart'
    show defaultSfSymbolForIcon;
import 'package:expense_tracker/core/widgets/glass_controls.dart'
    show GlassSegment;
import 'package:expense_tracker/core/widgets/native_liquid_glass_controls.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated **iOS 26 / iOS 27 Native Liquid Glass** segmented control.
///
/// Always mounts our custom Swift `UIGlassEffect` 120 FPS hold-and-swipe
/// segmented switch ([NativeLiquidGlassSegmentedControl]) when visible, and
/// yields a clean lightweight iOS glass track placeholder strictly while an
/// offscreen tab or frozen modal backdrop is inactive — never falling back to
/// Android/Material controls.
class IosGlassSegmentedControl<T> extends StatelessWidget {
  const IosGlassSegmentedControl({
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
    final count = segments.length;
    if (count == 0) return const SizedBox.shrink();

    final selectedIdx = segments
        .indexWhere((s) => s.value == selected)
        .clamp(0, count - 1);
    final trackHeight = compact ? 36.0 : 42.0;
    final fontSize = compact ? 12.5 : 13.5;
    final resolvedWidth = expand ? double.infinity : (width ?? count * 84.0);

    if (NativeGlassScope.canUseNative(context)) {
      final nativeTint = segments[selectedIdx].activeColor ?? selectedColor;
      final segmentTints = [
        for (final seg in segments) seg.activeColor ?? selectedColor,
      ];
      final sfSymbols = [
        for (final seg in segments)
          seg.sfSymbol ?? defaultSfSymbolForIcon(seg.icon),
      ];
      return SizedBox(
        height: trackHeight,
        width: resolvedWidth,
        child: NativeLiquidGlassSegmentedControl(
          labels: [for (final seg in segments) seg.label],
          sfSymbols: sfSymbols,
          segmentTints: segmentTints,
          selectedIndex: selectedIdx,
          height: trackHeight,
          fontSize: fontSize,
          directionLocked: directionLocked,
          tint: nativeTint,
          onValueChanged: (idx) {
            if (idx >= 0 && idx < count && idx != selectedIdx) {
              onChanged(segments[idx].value);
            }
          },
        ),
      );
    }

    // Lightweight iOS capsule placeholder strictly while offscreen or behind a
    // frozen modal snapshot so layout dimensions remain pixel-exact.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: trackHeight,
      width: resolvedWidth,
      decoration: BoxDecoration(
        color: isDark ? const Color(0x4D3A3A3E) : const Color(0x66FFFFFF),
        borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.72),
          width: 0.9,
        ),
      ),
    );
  }
}
