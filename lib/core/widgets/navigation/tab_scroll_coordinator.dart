import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Coordinates smooth "tap active bottom-navigation tab to scroll to top"
/// across all [StatefulShellRoute] branches on both iOS and Android.
class TabScrollCoordinator {
  final Map<int, ScrollController> _controllers = <int, ScrollController>{};

  void register(int branchIndex, ScrollController controller) {
    _controllers[branchIndex] = controller;
  }

  void unregister(int branchIndex, ScrollController controller) {
    if (identical(_controllers[branchIndex], controller)) {
      _controllers.remove(branchIndex);
    }
  }

  /// Smoothly scrolls the active [branchIndex]'s primary scroll view back to
  /// top when the user re-taps the already-selected bottom navigation tab.
  Future<void> scrollToTop(int branchIndex) async {
    final controller = _controllers[branchIndex];
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    if (position.pixels <= position.minScrollExtent + 0.5) return;
    await controller.animateTo(
      position.minScrollExtent,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }
}

/// Exposes [TabScrollCoordinator] cleanly to nested shell branch pages.
class TabScrollScope extends InheritedWidget {
  const TabScrollScope({
    required this.coordinator,
    required super.child,
    super.key,
  });

  final TabScrollCoordinator coordinator;

  static TabScrollCoordinator? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<TabScrollScope>()
        ?.coordinator;
  }

  @override
  bool updateShouldNotify(covariant TabScrollScope oldWidget) =>
      !identical(coordinator, oldWidget.coordinator);
}

/// Shared lifecycle mixin registering a page's primary vertical
/// [ScrollController] with [TabScrollCoordinator] cleanly and safely.
mixin BranchScrollMixin<T extends StatefulWidget> on State<T> {
  int get branchIndex;

  late final ScrollController branchScrollController = ScrollController();
  TabScrollCoordinator? _coordinator;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = TabScrollScope.maybeOf(context);
    if (!identical(_coordinator, next)) {
      _coordinator?.unregister(branchIndex, branchScrollController);
      _coordinator = next;
      _coordinator?.register(branchIndex, branchScrollController);
    }
  }

  @override
  void dispose() {
    _coordinator?.unregister(branchIndex, branchScrollController);
    branchScrollController.dispose();
    super.dispose();
  }
}
