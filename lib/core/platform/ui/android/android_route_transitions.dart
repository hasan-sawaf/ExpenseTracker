import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Clean, simple **Android / Material / Desktop / Web** page transitions for
/// Auth flows (`Login <-> Forgot Password / Create Account`) and top-level
/// session handoffs (`Onboarding -> Login`, `Login -> Main App`, and
/// `Main App -> Sign Out -> Login`).
///
/// Strictly isolated from `ui/ios/` so iOS 26/27 native Liquid Glass
/// transitions and `UiKitView` lifecycle rules remain untouched.

/// Builds a lightweight, zero-overlap cross-dissolve [Page] for Auth routes
/// hosted inside `AuthBackgroundShell` on Android / non-iOS-native platforms.
///
/// Replaces Material 3's default `ZoomPageTransitionsBuilder` (which zoomed a
/// transparent `AuthScaffold` directly over a stationary `LoginPage`).
/// Instead:
/// - Outgoing Auth screen fades smoothly out (`0.00 -> 0.40`) over the
///   continuous `AmbientBackground`.
/// - Incoming Auth screen fades smoothly in (`0.45 -> 1.00`) with zero zoom,
///   zero slide, zero overlapping text/cards, and 100% preserved `LoginPage`
///   form controller state.
Page<void> buildAndroidAuthRoutePage({
  required LocalKey key,
  required Widget child,
  bool isRootLanding = false,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    opaque: false,
    transitionDuration:
        isRootLanding ? Duration.zero : const Duration(milliseconds: 200),
    reverseTransitionDuration:
        isRootLanding ? Duration.zero : const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
      return _AndroidAuthFadeTransition(
        primary: animation,
        secondary: secondaryAnimation,
        isRootLanding: isRootLanding,
        child: pageChild,
      );
    },
  );
}

/// Builds a simple, smooth fade [Page] for top-level Android route handoffs
/// (`Onboarding -> Login`, `Login -> Main App`, and `Sign Out -> Login`).
///
/// Because every top-level shell paints a full opaque `AmbientBackground`,
/// `opaque: true` lets Flutter keep the outgoing route painted beneath the
/// incoming route until the 200ms fade completes — eliminating abrupt hard cuts
/// and dark background flashes.
Page<void> buildAndroidRootRoutePage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    opaque: true,
    transitionDuration: const Duration(milliseconds: 200),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
      return FadeTransition(
        opacity: animation.drive(_rootFadeCurve),
        child: pageChild,
      );
    },
  );
}

final Animatable<double> _rootFadeCurve = CurveTween(curve: Curves.easeOut);

class _AndroidAuthFadeTransition extends StatelessWidget {
  const _AndroidAuthFadeTransition({
    required this.primary,
    required this.secondary,
    required this.isRootLanding,
    required this.child,
  });

  /// Outgoing screen completes its fade-out by 40% of the transition.
  static const double _exitEnd = 0.40;

  /// Incoming screen starts its fade-in at 45%, guaranteeing zero overlap.
  static const double _enterStart = 0.45;

  final Animation<double> primary;
  final Animation<double> secondary;
  final bool isRootLanding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([primary, secondary]),
      builder: (context, innerChild) {
        final p = primary.value;
        final s = secondary.value;

        final double enterOpacity;
        if (isRootLanding) {
          enterOpacity = 1.0;
        } else if (p <= _enterStart) {
          enterOpacity = 0.0;
        } else {
          final enterT =
              ((p - _enterStart) / (1.0 - _enterStart)).clamp(0.0, 1.0);
          enterOpacity = Curves.easeOut.transform(enterT);
        }

        final double exitOpacity;
        if (s <= 0.0) {
          exitOpacity = 1.0;
        } else if (s >= _exitEnd) {
          exitOpacity = 0.0;
        } else {
          final exitT = (s / _exitEnd).clamp(0.0, 1.0);
          exitOpacity = 1.0 - Curves.easeOut.transform(exitT);
        }

        final opacity = (enterOpacity * exitOpacity).clamp(0.0, 1.0);
        final isSettled = (isRootLanding || p >= 0.999) && s <= 0.001;

        return IgnorePointer(
          ignoring: !isSettled,
          child: Opacity(
            opacity: isSettled ? 1.0 : opacity,
            child: innerChild,
          ),
        );
      },
      child: child,
    );
  }
}
