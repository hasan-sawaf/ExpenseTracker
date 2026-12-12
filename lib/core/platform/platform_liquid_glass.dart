import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Compile-time kill switch for native iOS 26/27+ Liquid Glass `CNTabBar`.
const bool kEnableNativeLiquidGlass = bool.fromEnvironment(
  'ENABLE_NATIVE_LIQUID_GLASS',
  defaultValue: true,
);

/// Minimum iOS major version required for authentic native UIKit Liquid Glass
/// APIs (introduced in iOS 26 and continued in iOS 27+).
const int kMinLiquidGlassIosMajorVersion = 26;

/// Platform detection & version gate for native iOS 26/27+ Liquid Glass
/// controls and visual styling.
///
/// - Call [initialize] once in `main()` before `runApp()`.
/// - On iOS 26+ (iOS 26, iOS 27, ...), [isIosNative] returns `true` so
///   supported controls mount authentic native UIKit Liquid Glass views
///   (`CNTabBar`, `UIGlassEffect` segmented controls, and glass `UIButton`s)
///   unless scoped out via `NativeGlassScope(allowNativeViews: false)`.
/// - On Android, legacy iOS (< 26), Desktop, Web, and tests, controls fall back
///   to 120 FPS pure-Flutter Liquid Glass styling.
abstract final class PlatformLiquidGlass {
  static int? _iosMajorVersion;
  static bool _initialized = false;

  /// Optional test hook to force native iOS Liquid Glass on/off in widget tests.
  @visibleForTesting
  static bool? isIosNativeOverride;

  /// Cached iOS major OS version (`null` on non-iOS or before [initialize]).
  static int? get iosMajorVersion => _iosMajorVersion;

  /// Detects and caches the iOS major OS version once at startup.
  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (kIsWeb || !Platform.isIOS) return;

    try {
      final info = await DeviceInfoPlugin()
          .iosInfo
          .timeout(const Duration(seconds: 2));
      final firstSegment = info.systemVersion.split('.').first;
      _iosMajorVersion = int.tryParse(firstSegment);
    } catch (_) {
      _iosMajorVersion = null;
    }
  }

  /// Returns `true` when running on iOS (any version) or forced via test override.
  static bool isIos(BuildContext context) {
    if (isIosNativeOverride == true) return true;
    if (kIsWeb) return false;
    return Theme.of(context).platform == TargetPlatform.iOS;
  }

  /// Returns `true` when the native iOS 26/27+ `CNTabBar` should render.
  static bool isIosNative(BuildContext context) {
    final override = isIosNativeOverride;
    if (override != null) return override;
    if (!kEnableNativeLiquidGlass || kIsWeb) return false;

    final platform = Theme.of(context).platform;
    if (platform != TargetPlatform.iOS) return false;

    final major = _iosMajorVersion;
    return major != null && major >= kMinLiquidGlassIosMajorVersion;
  }
}

/// Centralized bottom-navigation clearance constants for scrolled pages and
/// floating toasts across both native iOS `CNTabBar` and custom Flutter bars.
abstract final class AppBottomNavClearance {
  /// Base content height of the native iOS `CNTabBar`.
  static const double nativeBarBaseHeight = 52.0;

  /// Total vertical clearance needed by scrolled content below the bottom bar.
  static double contentBottomPadding(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    if (PlatformLiquidGlass.isIosNative(context)) {
      return nativeBarBaseHeight + bottomInset + 24.0;
    }
    return 108.0 + bottomInset;
  }

  /// Bottom margin for floating [SnackBar] toasts so they sit cleanly above
  /// either the native Liquid Glass `CNTabBar` or the custom floating pill bar.
  static double snackBarBottomMargin(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    if (PlatformLiquidGlass.isIosNative(context)) {
      return nativeBarBaseHeight + bottomInset + 18.0;
    }
    return 88.0;
  }
}
