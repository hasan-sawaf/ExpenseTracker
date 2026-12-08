import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/platform/ui/ios/auth_sequential_page.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/views/add_entry_page.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/auth/presentation/views/forgot_password_page.dart';
import 'package:expense_tracker/features/auth/presentation/views/login_page.dart';
import 'package:expense_tracker/features/auth/presentation/views/register_page.dart';
import 'package:expense_tracker/features/conversions/presentation/views/exchanges_page.dart';
import 'package:expense_tracker/features/navigation/presentation/views/app_shell_view.dart';
import 'package:expense_tracker/features/onboarding/presentation/views/onboarding_page.dart';
import 'package:expense_tracker/features/overview/presentation/views/overview_page.dart';
import 'package:expense_tracker/features/profile/presentation/views/profile_page.dart';
import 'package:expense_tracker/features/transaction_history/presentation/views/transactions_page.dart';
import 'package:go_router/go_router.dart';

/// Declarative route paths for the Money Tracker application.
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String overview = '/overview';
  static const String add = '/add';
  static const String exchanges = '/exchanges';
  static const String transactions = '/transactions';
  static const String profile = '/profile';
}

/// Builds the application [GoRouter] guarded by onboarding & real auth state.
GoRouter createAppRouter(AuthController authController) {
  return GoRouter(
    initialLocation: AppRoutes.overview,
    refreshListenable: authController.routerRefreshNotifier,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final hasSeenOnboarding = authController.hasSeenOnboarding.value;
      final isAuthenticated = authController.isAuthenticated;

      final isAuthRoute = location == AppRoutes.login ||
          location == AppRoutes.register ||
          location == AppRoutes.forgotPassword;

      if (!hasSeenOnboarding) {
        return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
      }

      if (!isAuthenticated) {
        return isAuthRoute ? null : AppRoutes.login;
      }

      if (location == AppRoutes.onboarding || isAuthRoute) {
        return AppRoutes.overview;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const OnboardingPage(),
        ),
      ),
      // Passive pastel canvas shell around Auth routes (zero stacked buttons;
      // each Auth page owns its own header & sequential zero-overlap transition).
      ShellRoute(
        pageBuilder: (context, state, child) => NoTransitionPage<void>(
          key: state.pageKey,
          child: AuthBackgroundShell(child: child),
        ),
        routes: [
          GoRoute(
            path: AppRoutes.login,
            name: 'login',
            pageBuilder: (context, state) => buildAuthRoutePage(
              context: context,
              key: state.pageKey,
              isRootLanding: true,
              child: const LoginPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.register,
            name: 'register',
            pageBuilder: (context, state) => buildAuthRoutePage(
              context: context,
              key: state.pageKey,
              child: const RegisterPage(),
            ),
          ),
          GoRoute(
            path: AppRoutes.forgotPassword,
            name: 'forgotPassword',
            pageBuilder: (context, state) => buildAuthRoutePage(
              context: context,
              key: state.pageKey,
              child: const ForgotPasswordPage(),
            ),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) =>
            NoTransitionPage<void>(
          key: state.pageKey,
          child: AppShellView(navigationShell: navigationShell),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.overview,
                name: 'overview',
                builder: (context, state) => const BranchNativeGlassHost(
                  branchIndex: 0,
                  child: OverviewPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.add,
                name: 'add',
                builder: (context, state) => const BranchNativeGlassHost(
                  branchIndex: 1,
                  child: AddEntryPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.exchanges,
                name: 'exchanges',
                builder: (context, state) => const BranchNativeGlassHost(
                  branchIndex: 2,
                  child: ExchangesPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transactions,
                name: 'transactions',
                builder: (context, state) => const BranchNativeGlassHost(
                  branchIndex: 3,
                  child: TransactionsPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: 'profile',
                builder: (context, state) => const BranchNativeGlassHost(
                  branchIndex: 4,
                  child: ProfilePage(),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
