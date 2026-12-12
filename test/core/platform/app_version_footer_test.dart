import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_localizations;
import 'package:expense_tracker/core/platform/app_version_service.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/core/session/account_session_coordinator.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/widgets/app_version_footer.dart';
import 'package:expense_tracker/features/auth/data/firebase_auth_service.dart';
import 'package:expense_tracker/features/auth/domain/entities/app_user.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/auth/presentation/views/login_page.dart';
import 'package:expense_tracker/features/profile/presentation/views/profile_page.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockSessionCoordinator extends Mock
    implements AccountSessionCoordinator {}

class _InMemorySettingsRepo implements SettingsRepository {
  AppSettings _settings = const AppSettings();

  @override
  AppSettings loadSettings({String? uid}) => _settings;

  @override
  Future<void> saveLocale(Locale locale) async =>
      _settings = _settings.copyWith(locale: locale);

  @override
  Future<void> saveThemeMode(ThemeMode mode) async =>
      _settings = _settings.copyWith(themeMode: mode);

  @override
  Future<void> saveBalanceCurrency(CurrencyCode currency, {String? uid}) async =>
      _settings = _settings.copyWith(balanceCurrency: currency);

  @override
  Future<void> saveDailyRate(double rate, {String? uid}) async =>
      _settings = _settings.copyWith(dailyRate: rate);

  @override
  Future<void> saveManualDailyRate(double rate, {String? uid}) async =>
      _settings = _settings.copyWith(manualDailyRate: rate);

  @override
  Future<void> saveSypDenomination(SypDenomination unit, {String? uid}) async =>
      _settings = _settings.copyWith(sypDenomination: unit);

  @override
  Future<void> saveExchangeRateMode(
    ExchangeRateMode mode, {
    String? uid,
  }) async =>
      _settings = _settings.copyWith(exchangeRateMode: mode);

  @override
  Future<void> saveLiveFeedSource(
    ExchangeRateFeedSource source, {
    String? uid,
  }) async =>
      _settings = _settings.copyWith(liveFeedSource: source);

  @override
  Future<void> saveCachedLiveRate(
    LiveExchangeRateEntity rate, {
    String? uid,
  }) async {}
}

Future<void> _registerPageDependencies({bool signedIn = false}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final secureStorage = SecureStorageService();

  final connectivity = ConnectivityMonitor(
    overrideStream: const Stream<bool>.empty(),
    initialOnline: true,
    debounceDuration: Duration.zero,
  );
  await connectivity.initialize();

  final storage = AccountHiveStorage(
    secureStorage: secureStorage,
    legacyPrefs: prefs,
  );
  final syncEngine = OfflineSyncEngine(
    storage: storage,
    connectivity: connectivity,
    observeLifecycle: false,
  );
  syncEngine.onInit();

  final settingsCtrl = AppSettingsController(
    repository: _InMemorySettingsRepo(),
    connectivityMonitor: connectivity,
  );
  final coordinator = _MockSessionCoordinator();
  when(() => coordinator.activeUid).thenReturn(signedIn ? 'uid_demo' : null);
  when(coordinator.teardownSession).thenAnswer((_) async {});

  final authService = FirebaseAuthService(
    prefs: prefs,
    secureStorage: secureStorage,
  );
  final authCtrl = AuthController(
    authService: authService,
    prefs: prefs,
    sessionCoordinator: coordinator,
  );
  if (signedIn) {
    authCtrl.user.value = const AppUser(
      uid: 'uid_demo',
      email: 'demo@example.com',
      displayName: 'Demo User',
      isCloudAccount: true,
    );
  }

  Get.put<ConnectivityMonitor>(connectivity);
  Get.put<OfflineSyncEngine>(syncEngine);
  Get.put<AppSettingsController>(settingsCtrl);
  Get.put<AuthController>(authCtrl);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    AppVersionService.resetForTesting();
    PlatformLiquidGlass.isIosNativeOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('expense_tracker/app_info'),
      null,
    );
    Get.reset();
  });

  group('AppVersionService', () {
    test('formatShortVersion returns strictly X.Y.Z without +build suffix', () {
      expect(AppVersionService.formatShortVersion('1.0.0+1'), '1.0.0');
      expect(AppVersionService.formatShortVersion('2.4.12+99'), '2.4.12');
      expect(AppVersionService.formatShortVersion('v1.2+5'), '1.2.0');
      expect(AppVersionService.formatShortVersion('3.5.7.9+42'), '3.5.7');
      expect(AppVersionService.formatShortVersion('1.0.0-beta.1+3'), '1.0.0');
      expect(AppVersionService.formatShortVersion(''), '1.0.0');
      expect(AppVersionService.formatShortVersion(null), '1.0.0');
    });

    test('initialize fetches native version via channel and strips +build',
        () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('expense_tracker/app_info'),
        (MethodCall call) async {
          if (call.method == 'getAppVersion') {
            return '1.4.2+17';
          }
          return null;
        },
      );

      AppVersionService.resetForTesting();
      await AppVersionService.initialize();

      expect(AppVersionService.version, '1.4.2');
      expect(AppVersionService.version.contains('+'), isFalse);
    });
  });

  group('AppVersionFooter UI', () {
    testWidgets('renders localized label and 3-part version in EN and AR',
        (WidgetTester tester) async {
      AppVersionService.setVersionForTesting('1.0.0+1');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            // ignore: deprecated_member_use
            flutter_localizations.GlobalCupertinoLocalizations.delegate,
            flutter_localizations.GlobalWidgetsLocalizations.delegate,
          ],
          home: const Scaffold(body: AppVersionFooter()),
        ),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('app_version_footer')), findsOneWidget);
      expect(find.text('Version'), findsOneWidget);
      expect(find.text('1.0.0'), findsOneWidget);
      expect(find.textContaining('+1'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            // ignore: deprecated_member_use
            flutter_localizations.GlobalCupertinoLocalizations.delegate,
            flutter_localizations.GlobalWidgetsLocalizations.delegate,
          ],
          home: const Scaffold(body: AppVersionFooter()),
        ),
      );
      await tester.pump();

      expect(find.text('الإصدار'), findsOneWidget);
      expect(find.text('1.0.0'), findsOneWidget);
      expect(find.textContaining('+1'), findsNothing);
    });

    testWidgets('LoginPage displays app version footer without +1',
        (WidgetTester tester) async {
      PlatformLiquidGlass.isIosNativeOverride = false;
      AppVersionService.setVersionForTesting('1.0.0+1');
      await _registerPageDependencies(signedIn: false);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light().copyWith(platform: TargetPlatform.android),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            // ignore: deprecated_member_use
            flutter_localizations.GlobalCupertinoLocalizations.delegate,
            flutter_localizations.GlobalWidgetsLocalizations.delegate,
          ],
          home: const LoginPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('app_version_footer')), findsOneWidget);
      expect(find.text('1.0.0'), findsOneWidget);
      expect(find.textContaining('+1'), findsNothing);
    });

    testWidgets('ProfilePage displays app version footer without +1',
        (WidgetTester tester) async {
      PlatformLiquidGlass.isIosNativeOverride = false;
      AppVersionService.setVersionForTesting('1.0.0+1');
      await _registerPageDependencies(signedIn: true);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light().copyWith(platform: TargetPlatform.android),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            // ignore: deprecated_member_use
            flutter_localizations.GlobalCupertinoLocalizations.delegate,
            flutter_localizations.GlobalWidgetsLocalizations.delegate,
          ],
          home: const Scaffold(body: ProfilePage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('app_version_footer')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('app_version_footer')), findsOneWidget);
      expect(find.text('1.0.0'), findsOneWidget);
      expect(find.textContaining('+1'), findsNothing);
    });
  });
}
