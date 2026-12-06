import 'package:expense_tracker/features/add_edit_transaction/presentation/views/add_entry_page.dart';
import 'package:expense_tracker/features/navigation/presentation/views/app_shell_view.dart';
import 'package:expense_tracker/features/overview/presentation/views/overview_page.dart';
import 'package:expense_tracker/features/transaction_history/presentation/views/transactions_page.dart';
import 'package:go_router/go_router.dart';

/// Declarative route paths for the Money Tracker application.
abstract final class AppRoutes {
  static const String overview = '/overview';
  static const String add = '/add';
  static const String transactions = '/transactions';
}

/// Application [GoRouter] using [StatefulShellRoute.indexedStack] so each tab
/// preserves its scroll position and nested state cleanly.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.overview,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AppShellView(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.overview,
              name: 'overview',
              builder: (context, state) => const OverviewPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.add,
              name: 'add',
              builder: (context, state) => const AddEntryPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.transactions,
              name: 'transactions',
              builder: (context, state) => const TransactionsPage(),
            ),
          ],
        ),
      ],
    ),
  ],
);
