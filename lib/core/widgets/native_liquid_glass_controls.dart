import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Genuine native iOS 26 / iOS 27 Liquid Glass segmented switch backed by our
/// custom Swift `ExpenseTrackerLiquidGlassSegmentedPlatformView` using Apple's
/// `UIGlassEffect` (`.regular` settled pill + `.clear` interactive magnifying
/// drag lens) in `ios/Runner/AppDelegate.swift`.
///
/// Key guarantees:
/// - **1:1 `UITabBar`-grade hold-and-swipe Liquid Glass physics**: touch down
///   anywhere, hold & slide left/right at 120 FPS with elastic velocity stretch,
///   rubber-band edge bounce, crystal-clear refractive glass loupe, and native
///   Taptic Engine ticks — firing `onValueChanged` cleanly on commit so Flutter
///   never janks mid-swipe.
/// - **Clean per-segment color animation**: smoothly interpolates label/icon
///   and luminous glass tint colors continuously across colored segments (e.g.
///   `Expense` Rose <-> `Income` Emerald, `All` Blue <-> `Expenses` <-> `Income`)
///   with zero muddy background or white-on-clear-glass readability clash.
/// - **SF Symbol + label side-by-side** and explicit LTR-lock / Arabic RTL support.
class NativeLiquidGlassSegmentedControl extends StatefulWidget {
  const NativeLiquidGlassSegmentedControl({
    required this.labels,
    required this.selectedIndex,
    required this.onValueChanged,
    required this.height,
    required this.fontSize,
    required this.directionLocked,
    this.tint,
    this.sfSymbols,
    this.segmentTints,
    this.enabled = true,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onValueChanged;
  final double height;
  final double fontSize;
  final bool directionLocked;
  final Color? tint;
  final List<String?>? sfSymbols;
  final List<Color?>? segmentTints;
  final bool enabled;

  @override
  State<NativeLiquidGlassSegmentedControl> createState() =>
      _NativeLiquidGlassSegmentedControlState();
}

class _NativeLiquidGlassSegmentedControlState
    extends State<NativeLiquidGlassSegmentedControl> {
  MethodChannel? _channel;
  Map<String, dynamic>? _lastParams;

  Map<String, dynamic> _buildParams(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final symbols = List<String>.generate(
      widget.labels.length,
      (i) => (widget.sfSymbols != null && i < widget.sfSymbols!.length)
          ? (widget.sfSymbols![i] ?? '')
          : '',
    );
    final perSegmentTints = List<int>.generate(
      widget.labels.length,
      (i) {
        final Color? c =
            (widget.segmentTints != null && i < widget.segmentTints!.length)
                ? widget.segmentTints![i]
                : widget.tint;
        // Encode null tint as 0 so StandardMessageCodec passes a clean Int array.
        return c?.toARGB32() ?? 0;
      },
    );
    return <String, dynamic>{
      'labels': List<String>.of(widget.labels),
      'sfSymbols': symbols,
      'segmentTints': perSegmentTints,
      'selectedIndex': widget.selectedIndex,
      'isDark': isDark,
      'isRtl': isRtl,
      'directionLocked': widget.directionLocked,
      'enabled': widget.enabled,
      'fontSize': widget.fontSize,
      'tint': widget.tint?.toARGB32(),
    };
  }

  bool _paramsEqual(Map<String, dynamic>? a, Map<String, dynamic> b) {
    if (a == null || a.length != b.length) return false;
    for (final entry in b.entries) {
      final prev = a[entry.key];
      final next = entry.value;
      if (prev is List && next is List) {
        if (!listEquals(prev, next)) return false;
      } else if (prev != next) {
        return false;
      }
    }
    return true;
  }

  @override
  void didUpdateWidget(covariant NativeLiquidGlassSegmentedControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    _pushUpdate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pushUpdate();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _onPlatformViewCreated(int id) {
    final ch = MethodChannel('expense_tracker/liquid_glass_segmented_$id');
    _channel = ch;
    ch.setMethodCallHandler((call) async {
      if (call.method == 'valueChanged' && call.arguments is Map) {
        final idx = ((call.arguments as Map)['index'] as num?)?.toInt();
        if (idx != null && mounted) {
          if (_lastParams != null) {
            _lastParams = <String, dynamic>{
              ..._lastParams!,
              'selectedIndex': idx,
            };
          }
          widget.onValueChanged(idx);
        }
      }
      return null;
    });
  }

  Future<void> _pushUpdate() async {
    final ch = _channel;
    if (ch == null || !mounted) return;
    final nextParams = _buildParams(context);
    if (_paramsEqual(_lastParams, nextParams)) return;
    _lastParams = nextParams;
    try {
      await ch.invokeMethod('update', nextParams);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      // Headless widget-test representation when `isIosNativeOverride` is true
      // on Windows/Linux test runners without a live iOS UiKitView engine.
      return SizedBox(
        height: widget.height,
        child: Row(
          children: List.generate(widget.labels.length, (i) {
            return Expanded(
              child: GestureDetector(
                onTap: widget.enabled ? () => widget.onValueChanged(i) : null,
                child: Center(child: Text(widget.labels[i])),
              ),
            );
          }),
        ),
      );
    }

    final creationParams = _buildParams(context);
    _lastParams ??= creationParams;

    return SizedBox(
      height: widget.height,
      child: UiKitView(
        viewType: 'expense_tracker/liquid_glass_segmented',
        creationParams: creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _onPlatformViewCreated,
        gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
          Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer()),
        },
      ),
    );
  }
}

/// Genuine native iOS 26 / iOS 27 Liquid Glass `UIButton` backed by our custom
/// Swift `ExpenseTrackerLiquidGlassButtonPlatformView` in
/// `ios/Runner/AppDelegate.swift`.
///
/// Supports:
/// - `UIButton.Configuration.prominentGlass()` & `.glass()` with `.capsule`.
/// - SF Symbol icon + label side-by-side AND round icon-only mode (`.zero`
///   content insets so `36–40px` circular buttons never crush their icon).
/// - Calibrated `titleTextAttributesTransformer` font size (no oversized 17pt
///   Dynamic Type or shrunken text on compact pills like `1$ = 11,500`).
/// - Native `showsActivityIndicator` spinner during `isLoading`.
/// - Synchronous Frame-1 pill width calculation via [TextPainter] when
///   `expand == false` (zero 80px jump).
class NativeLiquidGlassButton extends StatefulWidget {
  const NativeLiquidGlassButton({
    required this.label,
    required this.variantName,
    required this.height,
    required this.fontSize,
    required this.expand,
    this.onPressed,
    this.sfSymbol,
    this.iconSize = 16.0,
    this.tint,
    this.filledDestructive = false,
    this.isIconOnly = false,
    this.isLoading = false,
    this.fixedWidth,
    this.horizontalPadding,
    this.backingPlaceholder,
    super.key,
  });

  final String label;
  final String variantName;
  final double height;
  final double fontSize;
  final bool expand;
  final VoidCallback? onPressed;
  final String? sfSymbol;
  final double iconSize;
  final Color? tint;
  final bool filledDestructive;
  final bool isIconOnly;
  final bool isLoading;
  final double? fixedWidth;
  final double? horizontalPadding;

  /// Optional pixel-matched pure-Flutter capsule painted on Slice 0 directly
  /// behind `UiKitView` ONLY during the 1–2 frames UIKit takes to create and
  /// composite a newly-mounted prominent `UIButton` (eliminates any 1-frame
  /// blank disappearance on route return with zero extra overlay).
  final Widget? backingPlaceholder;

  @override
  State<NativeLiquidGlassButton> createState() =>
      _NativeLiquidGlassButtonState();
}

class _NativeLiquidGlassButtonState extends State<NativeLiquidGlassButton> {
  MethodChannel? _channel;
  Map<String, dynamic>? _lastParams;
  bool _platformViewReady = false;
  Timer? _readyTimer;

  Map<String, dynamic> _buildParams(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return <String, dynamic>{
      'label': widget.label,
      'sfSymbol': widget.sfSymbol,
      'variant': widget.variantName,
      'filledDestructive': widget.filledDestructive,
      'isIconOnly': widget.isIconOnly,
      'isCompact': widget.height <= 42.0,
      'enabled': widget.onPressed != null && !widget.isLoading,
      'isLoading': widget.isLoading,
      'isDark': isDark,
      'isRtl': isRtl,
      'fontSize': widget.fontSize,
      'iconSize': widget.iconSize,
      'tint': widget.tint?.toARGB32(),
    };
  }

  double _measureIntrinsicWidth(BuildContext context) {
    if (widget.fixedWidth != null) return widget.fixedWidth!;
    if (widget.isIconOnly) return widget.height;

    final textScale = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(
        text: widget.label,
        style: TextStyle(
          fontSize: widget.fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: textScale,
    )..layout();

    final hasIcon = widget.sfSymbol != null && widget.sfSymbol!.isNotEmpty;
    // Account for wider multi-glyph SF Symbols (e.g. `arrow.left.arrow.right`)
    // plus UIButton's native imagePadding so compact pills never truncate.
    final iconWidth = hasIcon ? (widget.iconSize * 1.45 + 10.0) : 0.0;
    final hPad = widget.variantName == 'plain'
        ? 22.0
        : (widget.horizontalPadding != null
            ? widget.horizontalPadding! * 2 + 8.0
            : (widget.height <= 42.0 ? 30.0 : 38.0));
    return (painter.width + iconWidth + hPad).ceilToDouble().clamp(44.0, 340.0);
  }

  @override
  void didUpdateWidget(covariant NativeLiquidGlassButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _pushUpdate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pushUpdate();
  }

  @override
  void dispose() {
    _readyTimer?.cancel();
    _readyTimer = null;
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _onPlatformViewCreated(int id) {
    final ch = MethodChannel('expense_tracker/liquid_glass_button_$id');
    _channel = ch;
    ch.setMethodCallHandler((call) async {
      if (call.method == 'pressed' &&
          mounted &&
          !widget.isLoading &&
          widget.onPressed != null) {
        widget.onPressed!();
      }
      return null;
    });
    if (!_platformViewReady && widget.backingPlaceholder != null) {
      _readyTimer?.cancel();
      _readyTimer = Timer(const Duration(milliseconds: 45), () {
        if (mounted && !_platformViewReady) {
          setState(() => _platformViewReady = true);
        }
      });
    }
  }

  Future<void> _pushUpdate() async {
    final ch = _channel;
    if (ch == null || !mounted) return;
    final nextParams = _buildParams(context);
    if (_lastParams != null && mapEquals(_lastParams, nextParams)) return;
    _lastParams = nextParams;
    try {
      await ch.invokeMethod('update', nextParams);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final double width = widget.isIconOnly
        ? (widget.fixedWidth ?? widget.height)
        : widget.expand
            ? double.infinity
            : _measureIntrinsicWidth(context);

    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return SizedBox(
        width: width,
        height: widget.height,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.isLoading ? null : widget.onPressed,
          child: Center(
            child: widget.isIconOnly
                ? const SizedBox.shrink()
                : Text(widget.label),
          ),
        ),
      );
    }

    final creationParams = _buildParams(context);
    _lastParams ??= creationParams;

    final uiKitView = UiKitView(
      viewType: 'expense_tracker/liquid_glass_button',
      creationParams: creationParams,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _onPlatformViewCreated,
      gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
        Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
      },
    );

    if (widget.backingPlaceholder != null && !_platformViewReady) {
      return SizedBox(
        width: width,
        height: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(child: widget.backingPlaceholder!),
            uiKitView,
          ],
        ),
      );
    }

    return SizedBox(
      width: width,
      height: widget.height,
      child: uiKitView,
    );
  }
}
