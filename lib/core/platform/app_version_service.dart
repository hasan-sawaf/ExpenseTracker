import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Fetches and caches the native application version string (e.g. `1.0.0`)
/// directly from Android `PackageInfo.versionName` or iOS/macOS
/// `CFBundleShortVersionString`, stripping any `+build` suffix so only the
/// first three dot-separated version numbers (`major.minor.patch`) are shown.
abstract final class AppVersionService {
  static const MethodChannel _channel = MethodChannel(
    'expense_tracker/app_info',
  );

  /// Fallback version kept in sync with `pubspec.yaml` when the native channel
  /// is unavailable (e.g., headless tests, desktop, or web).
  static const String fallbackVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );

  static String _version = formatShortVersion(fallbackVersion);
  static bool _initialized = false;

  /// Current formatted app version (`X.Y.Z`, never includes `+build`).
  static String get version => _version;

  /// Reads the native app version once at startup with a short timeout so
  /// initialization can never block app launch.
  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (kIsWeb) return;

    try {
      final raw = await _channel
          .invokeMethod<String>('getAppVersion')
          .timeout(const Duration(seconds: 1));
      if (raw != null && raw.trim().isNotEmpty) {
        _version = formatShortVersion(raw);
      }
    } catch (_) {
      // Keep fallback version when channel is not registered (tests / web / desktop).
    }
  }

  /// Normalizes any raw version string (such as `1.0.0+1`, `v2.4.12+88`,
  /// `1.2`, or `1.0.0.5`) to strictly the first three dot-separated numeric
  /// parts (`X.Y.Z`), with no `+build` suffix.
  static String formatShortVersion(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return '1.0.0';

    // Remove any `+build` or `-prerelease` suffix and optional leading `v`.
    var base = trimmed.split('+').first.split('-').first.trim();
    if (base.startsWith('v') || base.startsWith('V')) {
      base = base.substring(1).trim();
    }

    final rawSegments = base.split('.');
    final numericSegments = <String>[];
    for (final segment in rawSegments) {
      final match = RegExp(r'\d+').firstMatch(segment.trim());
      if (match != null) {
        numericSegments.add(match.group(0)!);
      }
      if (numericSegments.length == 3) break;
    }

    if (numericSegments.isEmpty) return '1.0.0';
    while (numericSegments.length < 3) {
      numericSegments.add('0');
    }
    return '${numericSegments[0]}.${numericSegments[1]}.${numericSegments[2]}';
  }

  @visibleForTesting
  static void setVersionForTesting(String? raw) {
    _version = formatShortVersion(raw);
    _initialized = true;
  }

  @visibleForTesting
  static void resetForTesting() {
    _version = formatShortVersion(fallbackVersion);
    _initialized = false;
  }
}
