import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

/// Reactive connectivity monitor backed by `connectivity_plus`.
///
/// Checks initial network state on startup (accurately detecting offline launch)
/// and debounces brief interface handoffs (e.g. Wi-Fi <-> cellular) before
/// notifying subscribers.
class ConnectivityMonitor extends GetxController {
  ConnectivityMonitor({
    Connectivity? connectivity,
    this.overrideStream,
    bool initialOnline = true,
    this.debounceDuration = const Duration(milliseconds: 500),
  })  : _connectivity = connectivity ?? Connectivity(),
        isOnline = initialOnline.obs;

  final Connectivity _connectivity;
  final Stream<bool>? overrideStream;
  final Duration debounceDuration;

  final RxBool isOnline;

  final StreamController<bool> _statusController =
      StreamController<bool>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  StreamSubscription<bool>? _overrideSub;
  Timer? _debounceTimer;
  Future<void>? _initFuture;

  /// Emits whenever debounced online state actually changes.
  Stream<bool> get onStatusChanged => _statusController.stream;

  @override
  void onInit() {
    super.onInit();
    unawaited(initialize());
  }

  /// Ensures initial connectivity state has been checked before returning.
  ///
  /// Concurrent callers (e.g. `onInit()` + `await connectivityMonitor.initialize()`)
  /// share the exact same in-flight Future so startup never proceeds with a stale
  /// `isOnline == true` value when the device launched offline.
  Future<void> initialize() {
    return _initFuture ??= _performInitialize();
  }

  Future<void> _performInitialize() async {
    final override = overrideStream;
    if (override != null) {
      _overrideSub = override.listen(_scheduleUpdate);
      return;
    }

    try {
      final initial = await _connectivity
          .checkConnectivity()
          .timeout(const Duration(seconds: 2));
      _applyImmediate(_isAnyConnected(initial));
    } catch (_) {
      // Keep default state if platform connectivity check isn't supported or times out.
    }

    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      _scheduleUpdate(_isAnyConnected(results));
    });
  }

  static bool _isAnyConnected(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  void _applyImmediate(bool online) {
    final changed = isOnline.value != online;
    isOnline.value = online;
    if (changed && !_statusController.isClosed) {
      _statusController.add(online);
    }
  }

  void _scheduleUpdate(bool nextOnline) {
    _debounceTimer?.cancel();
    if (debounceDuration == Duration.zero) {
      _applyImmediate(nextOnline);
      return;
    }
    _debounceTimer = Timer(debounceDuration, () {
      _applyImmediate(nextOnline);
    });
  }

  @override
  void onClose() {
    _debounceTimer?.cancel();
    _connectivitySub?.cancel();
    _overrideSub?.cancel();
    _statusController.close();
    super.onClose();
  }
}
