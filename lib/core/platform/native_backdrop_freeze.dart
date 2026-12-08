import 'dart:async';
import 'dart:ui' as ui;

import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Captures a pixel-exact native UIKit window snapshot of the background screen
/// right before opening a modal bottom sheet or dialog on iOS 26/27.
///
/// Why this exists:
/// - While a Flutter modal bottom sheet is open on top of a screen containing
///   multiple native iOS 26/27 `UiKitView`s (`UIButton`, `UISegmentedControl`,
///   `CNTabBar`), leaving background `UiKitView`s mounted causes iOS Impeller
///   to composite floating white overlay squares over the modal sheet.
/// - Conversely, unmounting background `UiKitView`s without freezing the
///   backdrop makes visible background controls snap into the Flutter/Android
///   fallback UI behind the dimmed scrim.
/// - Freezing a pixel-perfect native `UIWindow` snapshot behind the modal
///   barrier lets ALL background `UiKitView`s unmount cleanly (`0` background
///   PlatformViews = zero white squares) while the entire visible background
///   remains 100% pixel-identical authentic native iOS 26/27 Liquid Glass!
abstract final class NativeBackdropFreeze {
  static const MethodChannel _channel = MethodChannel(
    'expense_tracker/backdrop_snapshot',
  );

  /// Live frozen backdrop image (`null` when no modal is open).
  static final ValueNotifier<ui.Image?> snapshot = ValueNotifier<ui.Image?>(
    null,
  );

  /// Whether background native `UiKitView`s should currently be unmounted.
  ///
  /// Decoupled from [snapshot] to enable seamless **two-phase unfreeze**:
  /// 1. When the last modal closes, [unmountNativeViews] immediately flips to
  ///    `false` so background `UiKitView`s remount *underneath* the opaque
  ///    frozen [snapshot].
  /// 2. After UIKit finishes creating and compositing the newly-mounted native
  ///    controls (~60 ms + 1 frame), [snapshot] lifts — eliminating any 1-frame
  ///    blank blink on 60 Hz / 120 Hz ProMotion displays.
  static final ValueNotifier<bool> unmountNativeViews = ValueNotifier<bool>(
    false,
  );

  static int _activeModalCount = 0;
  static int _releaseGeneration = 0;
  static Timer? _overlayReleaseTimer;

  /// Returns `true` while a frozen native backdrop snapshot is active.
  static bool get isFrozen => snapshot.value != null;

  /// Clears any active frozen backdrop state in unit/widget tests.
  @visibleForTesting
  static void resetForTest() {
    _overlayReleaseTimer?.cancel();
    _overlayReleaseTimer = null;
    _releaseGeneration++;
    _activeModalCount = 0;
    unmountNativeViews.value = false;
    final prev = snapshot.value;
    snapshot.value = null;
    prev?.dispose();
  }

  /// Immediately cancels any pending Phase-2 unfreeze timer and disposes any
  /// frozen window snapshot (e.g. right before Sign Out redirects to Login).
  static void clearImmediately() {
    _overlayReleaseTimer?.cancel();
    _overlayReleaseTimer = null;
    _releaseGeneration++;
    _activeModalCount = 0;
    unmountNativeViews.value = false;
    final previous = snapshot.value;
    snapshot.value = null;
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        previous.dispose();
      });
    }
  }

  /// Runs [openModal] while holding a frozen pixel-exact native iOS backdrop
  /// snapshot (no-op on Android, Desktop, legacy iOS, and headless tests).
  ///
  /// When [keepFrozenIf] returns `true` for the modal's result (e.g. Sign Out
  /// confirmation that immediately swaps away `AppShellView`), background
  /// native `UiKitView`s are NOT remounted for 1 wasted frame; the caller MUST
  /// call [clearImmediately] once the route replacement completes.
  static Future<T?> runWithFrozenBackdrop<T>(
    BuildContext context,
    Future<T?> Function() openModal, {
    bool Function(T? result)? keepFrozenIf,
  }) async {
    final shouldFreeze = defaultTargetPlatform == TargetPlatform.iOS &&
        PlatformLiquidGlass.isIosNative(context);

    if (!shouldFreeze) {
      return openModal();
    }

    // Cancel any pending Phase-2 overlay lift if a new modal opens quickly.
    _overlayReleaseTimer?.cancel();
    _overlayReleaseTimer = null;
    _releaseGeneration++;

    final isFirstModal = _activeModalCount == 0;
    _activeModalCount++;
    var keepFrozen = false;

    try {
      if (isFirstModal && snapshot.value == null) {
        final captured = await _captureNativeWindowImage();
        if (captured != null) {
          if (_activeModalCount > 0 && context.mounted) {
            snapshot.value = captured;
            unmountNativeViews.value = true;
            // Allow one frame for `AppShellView` to paint the frozen `RawImage`
            // and unmount background `UiKitView`s before the modal animates in.
            try {
              await WidgetsBinding.instance.endOfFrame
                  .timeout(const Duration(milliseconds: 80));
            } catch (_) {}
          } else {
            captured.dispose();
          }
        }
      } else if (snapshot.value != null && !unmountNativeViews.value) {
        unmountNativeViews.value = true;
        try {
          await WidgetsBinding.instance.endOfFrame
              .timeout(const Duration(milliseconds: 80));
        } catch (_) {}
      }

      if (!context.mounted) return null;
      final modalResult = await openModal();
      keepFrozen = keepFrozenIf?.call(modalResult) ?? false;
      return modalResult;
    } finally {
      _activeModalCount = (_activeModalCount - 1).clamp(0, 999);
      if (_activeModalCount == 0 && !keepFrozen) {
        // Phase 1: remount native UiKitViews underneath the opaque snapshot.
        unmountNativeViews.value = false;
        if (snapshot.value != null) {
          final gen = ++_releaseGeneration;
          _overlayReleaseTimer?.cancel();
          _overlayReleaseTimer = Timer(const Duration(milliseconds: 60), () {
            _overlayReleaseTimer = null;
            if (gen != _releaseGeneration || _activeModalCount > 0) return;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (gen != _releaseGeneration || _activeModalCount > 0) return;
              final previous = snapshot.value;
              snapshot.value = null;
              if (previous != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  previous.dispose();
                });
              }
            });
          });
        }
      }
    }
  }

  static Future<ui.Image?> _captureNativeWindowImage() async {
    try {
      final raw = await _channel
          .invokeMapMethod<String, dynamic>('capture')
          .timeout(const Duration(milliseconds: 250));
      if (raw == null) return null;

      final width = (raw['width'] as num?)?.toInt();
      final height = (raw['height'] as num?)?.toInt();
      final bytes = raw['bytes'];
      if (width == null ||
          height == null ||
          width <= 0 ||
          height <= 0 ||
          bytes is! Uint8List ||
          bytes.length < width * height * 4) {
        return null;
      }

      final completer = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        bytes,
        width,
        height,
        ui.PixelFormat.rgba8888,
        completer.complete,
      );
      return await completer.future
          .timeout(const Duration(milliseconds: 250));
    } catch (_) {
      return null;
    }
  }
}
