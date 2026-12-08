import 'dart:async';

import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/features/auth/domain/entities/app_user.dart';

/// Callback signature for attaching a ViewModel to a newly activated user scope.
typedef SessionAttachHandler = void Function(String uid, int sessionEpoch);

/// Callback signature for wiping a ViewModel cleanly on sign-out or switch.
typedef SessionResetHandler = void Function();

/// Single authoritative lifecycle owner for multi-account switching and sign-out.
///
/// Guarantees deterministic ordering via a serialized transition chain and a
/// monotonically increasing [sessionEpoch]:
/// - **Teardown**: bumps epoch -> stops cloud sync & timers -> wipes every
///   in-memory controller -> flushes & closes the outgoing user's Hive boxes.
/// - **Activation**: ensures prior scope is closed -> opens AES-256 Hive boxes
///   exclusively for the incoming UID -> loads account-scoped settings ->
///   attaches ViewModels -> starts sync engine.
class AccountSessionCoordinator {
  AccountSessionCoordinator({
    required this.storage,
    required this.syncEngine,
  });

  final AccountHiveStorage storage;
  final OfflineSyncEngine syncEngine;

  final List<SessionAttachHandler> _attachHandlers = [];
  final List<SessionResetHandler> _resetHandlers = [];

  int _sessionEpoch = 0;
  String? _activeUid;
  Future<void> _transitionChain = Future<void>.value();

  int get sessionEpoch => _sessionEpoch;
  String? get activeUid => _activeUid;

  void registerParticipant({
    SessionAttachHandler? onAttach,
    SessionResetHandler? onReset,
  }) {
    if (onAttach != null) _attachHandlers.add(onAttach);
    if (onReset != null) _resetHandlers.add(onReset);
  }

  /// Activates the isolated storage, preferences, ViewModels, and sync engine
  /// exclusively for [user].
  Future<void> activateSession(AppUser user) {
    return _enqueue(() async {
      final uid = user.uid.trim();
      if (uid.isEmpty) {
        await _teardownInternal();
        return;
      }

      if (_activeUid == uid && storage.activeUid == uid && storage.hasOpenScope) {
        return;
      }

      // Always tear down any previous user's state & boxes first.
      if (_activeUid != null || storage.hasOpenScope) {
        await _teardownInternal();
      }

      _sessionEpoch++;
      final epoch = _sessionEpoch;

      await storage.openForUser(uid);
      _activeUid = uid;

      // Attach ViewModels & account-scoped settings synchronously once boxes are open.
      for (final handler in _attachHandlers) {
        handler(uid, epoch);
      }

      // Start cloud sync & live snapshot reconciliation for this UID only.
      syncEngine.startForUser(
        uid: uid,
        sessionEpoch: epoch,
        isCloudAccount: user.isCloudAccount,
      );
    });
  }

  /// Tears down the currently active user session cleanly without losing their
  /// encrypted on-disk Hive boxes.
  Future<void> teardownSession() {
    return _enqueue(_teardownInternal);
  }

  /// Tears down the active session AND permanently erases all local encrypted
  /// Hive boxes, encryption keys, and legacy user-scoped preferences for [uid].
  Future<void> deleteUserDataAndTeardown(String uid) {
    final normalized = uid.trim();
    return _enqueue(() async {
      await _teardownInternal();
      if (normalized.isNotEmpty) {
        await storage.deleteUserCache(normalized);
        final legacyPrefs = storage.legacyPrefs;
        if (legacyPrefs != null) {
          await legacyPrefs.remove(
            '${AppConstants.prefLocalTransactionsPrefix}$normalized',
          );
        }
      }
    });
  }

  Future<void> _teardownInternal() async {
    _sessionEpoch++;
    _activeUid = null;

    // 1. Stop cloud listeners, retry timers, and in-flight sync loops.
    await syncEngine.stopAndDetach();

    // 2. Wipe all in-memory controller state & cancel local stream subscriptions.
    for (final handler in _resetHandlers) {
      handler();
    }

    // 3. Flush & close the outgoing user's encrypted Hive boxes from RAM.
    await storage.closeActiveScope();
  }

  Future<void> _enqueue(Future<void> Function() task) {
    final next = _transitionChain.then((_) => task());
    // Ensure a failed transition never permanently breaks subsequent transitions.
    _transitionChain = next.catchError((_) {});
    return next;
  }
}
