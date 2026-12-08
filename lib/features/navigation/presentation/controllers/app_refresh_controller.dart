import 'dart:async';

import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/features/overview/presentation/controllers/overview_controller.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:get/get.dart';

/// Result returned by [AppRefreshController.refreshAll].
enum AppRefreshResult {
  refreshed,
  offlineRefreshed,
  alreadyRefreshing,
}

/// Global MVVM ViewModel orchestrating full-application refresh from the
/// persistent header across all 5 shell tabs.
///
/// Coordinates:
/// 1. Cloud sync outbox drain + fresh remote snapshot/rate reconciliation via
///    [OfflineSyncEngine.forceRefresh] when online.
/// 2. Fresh live USD/SYP quote pull via [AppSettingsController.refreshLiveRate]
///    (applied automatically when Live API mode is active; cached silently when
///    Manual mode is active so custom manual rates are never overwritten).
/// 3. Silent reactive re-subscription on [OverviewController] and
///    [TransactionsController] so every screen reflects the freshest local and
///    cloud state with zero skeleton flicker.
class AppRefreshController extends GetxController {
  AppRefreshController({
    required this.settingsController,
    this.syncEngine,
    this.overviewController,
    this.transactionsController,
    this.minFeedbackDuration = const Duration(milliseconds: 350),
  });

  final AppSettingsController settingsController;
  final OfflineSyncEngine? syncEngine;
  final OverviewController? overviewController;
  final TransactionsController? transactionsController;
  final Duration minFeedbackDuration;

  final RxBool isRefreshing = false.obs;

  /// Resets transient loading state on sign-out / account switch.
  void resetForAccountChange() {
    isRefreshing.value = false;
  }

  /// Refreshes cloud sync, live exchange rate, and reactive local ViewModels.
  Future<AppRefreshResult> refreshAll() async {
    if (isRefreshing.value) return AppRefreshResult.alreadyRefreshing;

    isRefreshing.value = true;
    final stopwatch = Stopwatch()..start();
    final online = settingsController.isOnline.value;

    try {
      final tasks = <Future<Object?>>[];

      if (online) {
        if (syncEngine != null) {
          tasks.add(
            syncEngine!.forceRefresh().catchError((_) => false),
          );
        }
        if (settingsController.fetchLiveExchangeRate != null) {
          tasks.add(
            settingsController
                .refreshLiveRate(forceRefresh: true, applyIfActive: true)
                .catchError((_) => null),
          );
        }
      }

      if (tasks.isNotEmpty) {
        await Future.wait<Object?>(tasks);
      }

      // Silently re-read isolated encrypted Hive streams & recompute all views.
      overviewController?.refreshStream(silent: true);
      transactionsController?.refreshStream(silent: true);

      final remaining = minFeedbackDuration - stopwatch.elapsed;
      if (remaining > Duration.zero) {
        await Future<void>.delayed(remaining);
      }

      return online
          ? AppRefreshResult.refreshed
          : AppRefreshResult.offlineRefreshed;
    } finally {
      isRefreshing.value = false;
    }
  }
}
