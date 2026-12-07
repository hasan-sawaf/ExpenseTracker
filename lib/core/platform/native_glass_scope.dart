import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:material_ui/material_ui.dart';

/// Broadcasts the currently active bottom-navigation branch index AND whether
/// the root shell route is currently covered by a modal sheet/dialog down into
/// [StatefulShellRoute.indexedStack] branches.
///
/// Because `StatefulShellRoute.indexedStack` hosts each tab inside its own
/// nested branch `Navigator`, a branch's local `ModalRoute.of(context)` stays
/// `isCurrent == true` even when a root-navigator modal (`useRootNavigator: true`)
/// covers the screen. Propagating [isCoveredByModal] from the root `AppShellView`
/// guarantees every background tab immediately unmounts its `UiKitView`s whenever
/// ANY bottom sheet or dialog opens — eliminating iOS Impeller floating white
/// overlay squares across Overview, Add, Exchange, and Profile sheets.
class ActiveBranchScope extends InheritedWidget {
  const ActiveBranchScope({
    required this.activeIndex,
    required super.child,
    this.isCoveredByModal = false,
    super.key,
  });

  final int activeIndex;
  final bool isCoveredByModal;

  static int? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ActiveBranchScope>()
        ?.activeIndex;
  }

  static ActiveBranchScope? maybeScopeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ActiveBranchScope>();
  }

  @override
  bool updateShouldNotify(ActiveBranchScope oldWidget) =>
      activeIndex != oldWidget.activeIndex ||
      isCoveredByModal != oldWidget.isCoveredByModal;
}

/// Wraps a single `StatefulShellBranch` root page and enables native iOS 26/27
/// `UiKitView` controls strictly while [branchIndex] is the visible active tab
/// AND no root-navigator modal bottom sheet or dialog is covering the shell.
class BranchNativeGlassHost extends StatelessWidget {
  const BranchNativeGlassHost({
    required this.branchIndex,
    required this.child,
    super.key,
  });

  final int branchIndex;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = ActiveBranchScope.maybeScopeOf(context);
    final isActive = scope == null ||
        (!scope.isCoveredByModal && scope.activeIndex == branchIndex);
    return NativeGlassScope(
      allowNativeViews: isActive,
      child: child,
    );
  }
}

/// Lifecycle gate controlling whether descendant adaptive controls should mount
/// real native iOS 26/27 `UiKitView`s (`ExpenseTrackerLiquidGlassButton` /
/// `ExpenseTrackerLiquidGlassSegmentedControl`) or yield to an identical-size
/// Flutter glass frame (e.g. on hidden tabs or during full-screen page slides).
class NativeGlassScope extends InheritedWidget {
  const NativeGlassScope({
    required this.allowNativeViews,
    required super.child,
    this.ignoreRouteCover = false,
    super.key,
  });

  final bool allowNativeViews;

  /// When `true` (and [allowNativeViews] is `true`), keeps native iOS 26/27
  /// Liquid Glass mounted even when a modal bottom sheet covers lower parts of
  /// the screen (used for top-pinned header chrome like the Today's Rate pill
  /// that sits safely above every bottom sheet).
  final bool ignoreRouteCover;

  /// Returns `true` when the widget at [context] should mount a real native
  /// iOS 26/27 Liquid Glass `UiKitView`.
  static bool canUseNative(BuildContext context) {
    if (!PlatformLiquidGlass.isIosNative(context)) return false;

    final scope =
        context.dependOnInheritedWidgetOfExactType<NativeGlassScope>();
    if (scope != null) {
      if (!scope.allowNativeViews) return false;
      if (scope.ignoreRouteCover) return true;
    }

    // Yield background page PlatformViews ONLY when another modal route/dialog
    // is pushed ON TOP of this route (`!route.isCurrent && route.isActive`).
    // Do NOT yield when this route itself is popping/swiping down
    // (`!route.isCurrent && !route.isActive`), so bottom sheets remain in
    // authentic native iOS 26/27 Liquid Glass throughout slow drag & dismiss.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent && route.isActive) return false;

    return true;
  }

  @override
  bool updateShouldNotify(NativeGlassScope oldWidget) =>
      allowNativeViews != oldWidget.allowNativeViews ||
      ignoreRouteCover != oldWidget.ignoreRouteCover;
}

/// Keeps a parent route's native `UiKitView`s unmounted strictly while a child
/// route is covering or sliding off it (`secondaryAnimation != dismissed`).
///
/// Why `ModalRoute.isCurrent` alone is insufficient during iOS Cupertino
/// swipe-back: the moment a user taps Back or releases an edge swipe past 50%,
/// `Navigator.pop()` immediately marks the parent route `isCurrent == true`
/// while the popping child route is still covering 50%–100% of the screen and
/// animating off to the right. Waiting for `secondaryAnimation` to reach
/// `AnimationStatus.dismissed` prevents the parent route's `UiKitView`
/// (`Sign In`) from mounting mid-slide and glitching across the swiping page.
class SecondaryRouteNativeGlassGate extends StatefulWidget {
  const SecondaryRouteNativeGlassGate({required this.child, super.key});

  final Widget child;

  @override
  State<SecondaryRouteNativeGlassGate> createState() =>
      _SecondaryRouteNativeGlassGateState();
}

class _SecondaryRouteNativeGlassGateState
    extends State<SecondaryRouteNativeGlassGate> {
  Animation<double>? _secondary;
  bool _allowNative = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextSecondary = ModalRoute.of(context)?.secondaryAnimation;
    if (_secondary != nextSecondary) {
      _secondary?.removeListener(_sync);
      _secondary?.removeStatusListener(_handleStatus);
      _secondary = nextSecondary;
      _secondary?.addListener(_sync);
      _secondary?.addStatusListener(_handleStatus);
    }
    _sync();
  }

  void _handleStatus(AnimationStatus _) => _sync();

  void _sync() {
    final route = ModalRoute.of(context);
    final sec = _secondary;
    final coveredByChild =
        (route != null && !route.isCurrent && route.isActive) ||
            (sec != null &&
                (sec.status != AnimationStatus.dismissed || sec.value > 0.001));
    final nextAllow = !coveredByChild;
    if (nextAllow != _allowNative && mounted) {
      setState(() => _allowNative = nextAllow);
    }
  }

  @override
  void dispose() {
    _secondary?.removeListener(_sync);
    _secondary?.removeStatusListener(_handleStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NativeGlassScope(
      allowNativeViews: _allowNative,
      child: widget.child,
    );
  }
}

/// [NativeGlassScope] wrapper for modal bottom sheets.
///
/// Keeps authentic native Apple iOS 26/27 Liquid Glass controls mounted
/// continuously while the sheet opens, rests, is slowly swiped down, and
/// dismisses — never swapping to Flutter fallback mid-drag. Because our native
/// button/segmented views only register tap & horizontal-drag recognizers,
/// vertical bottom-sheet dragging remains smooth and uninterrupted while
/// [NativeGlassScope.canUseNative] still yields automatically if another modal
/// (such as a confirmation dialog) is pushed on top of the sheet.
class SheetNativeGlassGate extends StatelessWidget {
  const SheetNativeGlassGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return NativeGlassScope(
      allowNativeViews: true,
      child: child,
    );
  }
}
