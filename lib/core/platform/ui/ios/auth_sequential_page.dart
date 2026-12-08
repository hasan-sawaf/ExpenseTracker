import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/platform/ui/android/android_route_transitions.dart';
import 'package:expense_tracker/core/widgets/ambient_background.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Marks that an ancestor [AuthBackgroundShell] already paints the continuous
/// pastel [AmbientBackground] behind Auth routes so individual pages render
/// transparently during sequential transitions without double-painting blobs.
class AuthSharedBackgroundScope extends InheritedWidget {
  const AuthSharedBackgroundScope({
    required super.child,
    super.key,
  });

  static bool hasSharedBackground(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<AuthSharedBackgroundScope>() !=
        null;
  }

  @override
  bool updateShouldNotify(AuthSharedBackgroundScope oldWidget) => false;
}

/// Passive, zero-button Auth canvas wrapper used by GoRouter's Auth `ShellRoute`.
///
/// Hosts ONLY the continuous pastel [AmbientBackground] (zero `UiKitView`s,
/// zero stacked header controls) so the brief sequential handoff between Auth
/// pages glides seamlessly over the same pastel backdrop with zero flash.
class AuthBackgroundShell extends StatelessWidget {
  const AuthBackgroundShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AuthSharedBackgroundScope(
      child: AmbientBackground(child: child),
    );
  }
}

/// Broadcasts whether an Auth route is currently in its active visual phase of
/// a sequential transition.
///
/// When [isRendered] is `false`, `AuthScaffold` returns `const SizedBox.shrink()`
/// — completely unmounting its native `UiKitView`s while keeping the parent
/// page's `State` (e.g. typed email & password controllers) 100% alive.
///
/// Because outgoing routes flip `isRendered = false` at `secondary >= 0.46` and
/// incoming routes flip `isRendered = true` only at `primary > 0.54`, there is
/// an intentional 8% (~17ms / 1–2 frames at 120Hz) deadband where ZERO
/// `UiKitView`s overlap across two routes — making Flutter iOS Impeller
/// `FlutterOverlayView` slicing, punch-through, and black boxes mathematically
/// impossible.
class AuthRouteVisibilityScope extends InheritedWidget {
  const AuthRouteVisibilityScope({
    required this.isRendered,
    required super.child,
    super.key,
  });

  final bool isRendered;

  static bool isRenderedOf(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<AuthRouteVisibilityScope>()
            ?.isRendered ??
        true;
  }

  @override
  bool updateShouldNotify(AuthRouteVisibilityScope oldWidget) =>
      isRendered != oldWidget.isRendered;
}

/// Builds an Auth route [Page] that:
/// - On **iOS 26 / iOS 27**: uses a crisp 220ms zero-overlap sequential
///   glide-fade transition with a symmetric `0.46 .. 0.54` deadband so two Auth
///   pages never mount competing native `UiKitView`s simultaneously.
/// - On **Android / Desktop / Web**: delegates to [buildAndroidAuthRoutePage]
///   for a clean, simple zero-overlap fade over the continuous ambient canvas.
Page<void> buildAuthRoutePage({
  required BuildContext context,
  required LocalKey key,
  required Widget child,
  bool isRootLanding = false,
}) {
  if (!PlatformLiquidGlass.isIosNative(context)) {
    return buildAndroidAuthRoutePage(
      key: key,
      child: child,
      isRootLanding: isRootLanding,
    );
  }

  return CustomTransitionPage<void>(
    key: key,
    child: child,
    opaque: false,
    transitionDuration:
        isRootLanding ? Duration.zero : const Duration(milliseconds: 220),
    reverseTransitionDuration:
        isRootLanding ? Duration.zero : const Duration(milliseconds: 220),
    transitionsBuilder: (ctx, animation, secondaryAnimation, pageChild) {
      return _AuthSequentialTransition(
        primary: animation,
        secondary: secondaryAnimation,
        isRootLanding: isRootLanding,
        child: pageChild,
      );
    },
  );
}

class _AuthSequentialTransition extends StatelessWidget {
  const _AuthSequentialTransition({
    required this.primary,
    required this.secondary,
    required this.isRootLanding,
    required this.child,
  });

  /// Outgoing cutoff: route unmounts its `UiKitView`s once `secondary >= 0.46`.
  static const double _exitCutoff = 0.46;

  /// Incoming cutoff: route mounts its `UiKitView`s only once `primary > 0.54`.
  static const double _enterCutoff = 0.54;

  final Animation<double> primary;
  final Animation<double> secondary;
  final bool isRootLanding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final dirSign = isRtl ? -1.0 : 1.0;

    return AnimatedBuilder(
      animation: Listenable.merge([primary, secondary]),
      builder: (context, innerChild) {
        final p = primary.value;
        final s = secondary.value;

        // Compute visibility, opacity, and glide offset while keeping a 100%
        // CONSTANT widget tree topology (IgnorePointer -> Opacity -> Transform
        // -> AuthRouteVisibilityScope -> innerChild) across every animation
        // frame so page State (e.g. LoginPage's TextEditingControllers) and
        // active UiKitViews are NEVER unmounted/recreated at t=0 or t=220ms.
        final bool isRendered;
        double opacity = 1.0;
        double dx = 0.0;

        if (s >= _exitCutoff) {
          // Covered past the exit cutoff -> unmount UiKitViews via scope.
          isRendered = false;
          opacity = 0.0;
        } else if (!isRootLanding && p <= _enterCutoff) {
          // Incoming child waiting across the deadband for parent flush.
          isRendered = false;
          opacity = 0.0;
        } else {
          isRendered = true;
          if (s > 0.0) {
            final exitT = (s / _exitCutoff).clamp(0.0, 1.0);
            final eased = Curves.easeInOutCubic.transform(exitT);
            opacity = (1.0 - eased).clamp(0.0, 1.0);
            dx = -16.0 * eased * dirSign;
          } else if (!isRootLanding && p < 1.0) {
            final enterT =
                ((p - _enterCutoff) / (1.0 - _enterCutoff)).clamp(0.0, 1.0);
            final eased = Curves.easeOutCubic.transform(enterT);
            opacity = eased.clamp(0.0, 1.0);
            dx = 22.0 * (1.0 - eased) * dirSign;
          }
        }

        final isSettled =
            isRendered && (isRootLanding || p >= 0.999) && s <= 0.001;

        return IgnorePointer(
          ignoring: !isSettled,
          child: Opacity(
            opacity: isSettled ? 1.0 : opacity,
            child: Transform.translate(
              offset: isSettled ? Offset.zero : Offset(dx, 0),
              child: AuthRouteVisibilityScope(
                isRendered: isRendered,
                child: innerChild!,
              ),
            ),
          ),
        );
      },
      child: child,
    );
  }
}
