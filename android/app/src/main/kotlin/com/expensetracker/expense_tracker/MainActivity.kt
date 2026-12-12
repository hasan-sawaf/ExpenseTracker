package com.expensetracker.expense_tracker

import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(
      flutterEngine.dartExecutor.binaryMessenger,
      "expense_tracker/app_info"
    ).setMethodCallHandler { call, result ->
      if (call.method == "getAppVersion") {
        try {
          val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageInfo(
              packageName,
              PackageManager.PackageInfoFlags.of(0)
            )
          } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(packageName, 0)
          }
          result.success(packageInfo.versionName)
        } catch (_: Exception) {
          result.success(null)
        }
      } else {
        result.notImplemented()
      }
    }
  }
}
