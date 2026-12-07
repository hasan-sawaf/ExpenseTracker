import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoTextThemeData,
        CupertinoTheme,
        CupertinoThemeData,
        GlobalCupertinoLocalizations;
import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
// Required so `cupertino_native` (which still imports `flutter/cupertino.dart`)
// receives live dark/light CupertinoTheme brightness & localization updates.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as flutter_cupertino;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class MoneyTrackerApp extends StatefulWidget {
  const MoneyTrackerApp({super.key});

  @override
  State<MoneyTrackerApp> createState() => _MoneyTrackerAppState();
}

class _MoneyTrackerAppState extends State<MoneyTrackerApp> {
  bool _imagesPrecached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_imagesPrecached) {
      _imagesPrecached = true;
      unawaited(AppAssets.precacheAll(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsController = Get.find<AppSettingsController>();
    final router = Get.find<GoRouter>();

    return Obx(() {
      final settings = settingsController.settings.value;

      return MaterialApp.router(
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
        theme: AppTheme.light(isArabic: settings.isArabic),
        darkTheme: AppTheme.dark(isArabic: settings.isArabic),
        themeMode: settings.themeMode,
        // Switch Light <-> Dark atomically in a single synchronized frame so
        // native iOS 26/27 Liquid Glass controls (CNTabBar, UIButton,
        // UISegmentedControl) and Flutter surfaces never desync or flash
        // through muddy intermediate lerp frames.
        themeAnimationDuration: Duration.zero,
        locale: settings.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          flutter_cupertino.DefaultCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) {
          final theme = Theme.of(context);
          final fontFamily = AppTheme.fontFamilyFor(
            isArabic: settings.isArabic,
          );
          final mediaQuery = MediaQuery.of(context);
          final clampedTextScaler = mediaQuery.textScaler.clamp(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.10,
          );
          final isDark = theme.brightness == Brightness.dark;
          final overlayStyle = (isDark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark)
              .copyWith(statusBarColor: Colors.transparent);
          // Sync BOTH `package:cupertino_ui` and `package:flutter/cupertino.dart`
          // CupertinoThemes (brightness + app fontFamily), status bar contrast,
          // and DefaultTextStyle so Login/Auth & all screens render cleanly.
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlayStyle,
            child: MediaQuery(
              data: mediaQuery.copyWith(textScaler: clampedTextScaler),
              child: flutter_cupertino.CupertinoTheme(
                data: flutter_cupertino.CupertinoThemeData(
                  brightness: theme.brightness,
                  primaryColor: theme.colorScheme.primary,
                  textTheme: flutter_cupertino.CupertinoTextThemeData(
                    textStyle: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                child: CupertinoTheme(
                  data: CupertinoThemeData(
                    brightness: theme.brightness,
                    primaryColor: theme.colorScheme.primary,
                    textTheme: CupertinoTextThemeData(
                      textStyle: TextStyle(fontFamily: fontFamily),
                    ),
                  ),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(fontFamily: fontFamily),
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          );
        },
        routerConfig: router,
      );
    });
  }
}
