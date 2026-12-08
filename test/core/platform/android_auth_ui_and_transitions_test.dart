import 'dart:async';

import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/platform/ui/android/android_glass_button.dart';
import 'package:expense_tracker/core/platform/ui/android/android_google_auth_button.dart';
import 'package:expense_tracker/core/platform/ui/ios/auth_sequential_page.dart';
import 'package:expense_tracker/core/platform/ui/ios/ios_glass_button.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/core/session/account_session_coordinator.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/widgets/native_liquid_glass_controls.dart';
import 'package:expense_tracker/features/auth/data/firebase_auth_service.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/auth/presentation/views/forgot_password_page.dart';
import 'package:expense_tracker/features/auth/presentation/views/login_page.dart';
import 'package:expense_tracker/features/auth/presentation/views/register_page.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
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
  Future<void> saveSypDenomination(
    SypDenomination unit, {
    String? uid,
  }) async =>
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

ThemeData _androidTheme() =>
    AppTheme.light().copyWith(platform: TargetPlatform.android);

Future<void> _registerAuthTestDependencies() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final connectivity = ConnectivityMonitor(
    overrideStream: const Stream<bool>.empty(),
    initialOnline: true,
    debounceDuration: Duration.zero,
  );
  await connectivity.initialize();

  final settingsCtrl = AppSettingsController(
    repository: _InMemorySettingsRepo(),
    connectivityMonitor: connectivity,
  );
  final coordinator = _MockSessionCoordinator();
  when(() => coordinator.activeUid).thenReturn(null);
  when(coordinator.teardownSession).thenAnswer((_) async {});

  final authService = FirebaseAuthService(
    prefs: prefs,
    secureStorage: SecureStorageService(),
  );
  final authCtrl = AuthController(
    authService: authService,
    prefs: prefs,
    sessionCoordinator: coordinator,
  );

  Get.put<AppSettingsController>(settingsCtrl);
  Get.put<AuthController>(authCtrl);
  addTearDown(() {
    Get.reset();
    connectivity.dispose();
  });
}

void main() {
  tearDown(() {
    PlatformLiquidGlass.isIosNativeOverride = null;
  });

  group('Android Auth primary CTA buttons (fully rounded pill shape)', () {
    testWidgets(
      'Sign In, Send Reset Link, and Create Account buttons use StadiumBorder matching Continue with Google',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = false;
        await _registerAuthTestDependencies();

        Future<void> expectPillCta({
          required Widget page,
          required String label,
          required bool hasGoogleBtn,
        }) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: _androidTheme(),
              localizationsDelegates: const [AppLocalizations.delegate],
              supportedLocales: AppLocalizations.supportedLocales,
              home: page,
            ),
          );
          await tester.pumpAndSettle();

          final buttonFinder = find.ancestor(
            of: find.text(label),
            matching: find.byType(FilledButton),
          );
          expect(buttonFinder, findsOneWidget);

          final filledBtn = tester.widget<FilledButton>(buttonFinder);
          final resolvedShape = filledBtn.style?.shape?.resolve(<WidgetState>{});
          expect(resolvedShape, isA<StadiumBorder>());
          expect(tester.getSize(buttonFinder).height, 54.0);

          if (hasGoogleBtn) {
            final googleBtnFinder = find.byKey(
              const ValueKey('google_liquid_glass_btn'),
            );
            expect(googleBtnFinder, findsOneWidget);
            final googleBtn = tester.widget<OutlinedButton>(googleBtnFinder);
            expect(
              googleBtn.style?.shape?.resolve(<WidgetState>{}),
              isA<StadiumBorder>(),
            );
            expect(tester.getSize(googleBtnFinder).height, 54.0);
          }

          expect(find.byType(AndroidGlassButton), findsWidgets);
          expect(find.byType(IosGlassButton), findsNothing);
          expect(find.byType(NativeLiquidGlassButton), findsNothing);
        }

        await expectPillCta(
          page: const LoginPage(),
          label: 'Sign In',
          hasGoogleBtn: true,
        );
        await expectPillCta(
          page: const ForgotPasswordPage(),
          label: 'Send Reset Link',
          hasGoogleBtn: false,
        );
        await expectPillCta(
          page: const RegisterPage(),
          label: 'Create Account',
          hasGoogleBtn: true,
        );
      },
    );
  });

  group('Android Auth & Root Shell smooth fade transitions', () {
    testWidgets(
      'buildAuthRoutePage uses zero-overlap fade (never MaterialPage zoom) on Android and preserves LoginPage inputs',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = false;
        await _registerAuthTestDependencies();

        Page<void>? forgotPageBuilt;
        Page<void>? registerPageBuilt;

        final router = GoRouter(
          initialLocation: AppRoutes.login,
          routes: [
            ShellRoute(
              pageBuilder: (context, state, child) => buildRootShellRoutePage(
                context: context,
                key: state.pageKey,
                child: AuthBackgroundShell(child: child),
              ),
              routes: [
                GoRoute(
                  path: AppRoutes.login,
                  pageBuilder: (context, state) => buildAuthRoutePage(
                    context: context,
                    key: state.pageKey,
                    isRootLanding: true,
                    child: const LoginPage(),
                  ),
                ),
                GoRoute(
                  path: AppRoutes.forgotPassword,
                  pageBuilder: (context, state) {
                    forgotPageBuilt = buildAuthRoutePage(
                      context: context,
                      key: state.pageKey,
                      child: const ForgotPasswordPage(),
                    );
                    return forgotPageBuilt!;
                  },
                ),
                GoRoute(
                  path: AppRoutes.register,
                  pageBuilder: (context, state) {
                    registerPageBuilt = buildAuthRoutePage(
                      context: context,
                      key: state.pageKey,
                      child: const RegisterPage(),
                    );
                    return registerPageBuilt!;
                  },
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            theme: _androidTheme(),
            localizationsDelegates: const [AppLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        // Enter an email on LoginPage before pushing Forgot Password.
        final emailField = find.byType(TextField).first;
        await tester.enterText(emailField, 'android@example.com');
        await tester.pump();

        // Push Forgot Password -> verify CustomTransitionPage (NOT MaterialPage).
        router.push(AppRoutes.forgotPassword);
        await tester.pump();
        expect(forgotPageBuilt, isA<CustomTransitionPage<void>>());
        expect(forgotPageBuilt, isNot(isA<MaterialPage<void>>()));

        double opacityOf(Finder pageFinder) {
          final opacityWidget = tester.widget<Opacity>(
            find
                .ancestor(of: pageFinder, matching: find.byType(Opacity))
                .first,
          );
          return opacityWidget.opacity;
        }

        // Phase 1 (~40ms, t = 0.20): Login fading out, Forgot still invisible (zero overlap).
        await tester.pump(const Duration(milliseconds: 40));
        expect(opacityOf(find.byType(LoginPage)), greaterThan(0.0));
        expect(opacityOf(find.byType(LoginPage)), lessThan(1.0));
        expect(opacityOf(find.byType(ForgotPasswordPage)), 0.0);

        // Deadband (~85ms, t = 0.425): both at 0.0 over the continuous background.
        await tester.pump(const Duration(milliseconds: 45));
        expect(opacityOf(find.byType(LoginPage)), 0.0);
        expect(opacityOf(find.byType(ForgotPasswordPage)), 0.0);

        // Phase 2 (~140ms, t = 0.70): Forgot fading in, Login stays at 0.0.
        await tester.pump(const Duration(milliseconds: 55));
        expect(opacityOf(find.byType(LoginPage)), 0.0);
        expect(opacityOf(find.byType(ForgotPasswordPage)), greaterThan(0.0));
        expect(opacityOf(find.byType(ForgotPasswordPage)), lessThan(1.0));

        await tester.pumpAndSettle();
        expect(opacityOf(find.byType(ForgotPasswordPage)), 1.0);
        expect(find.text('Send Reset Link'), findsOneWidget);

        // Tap Back to Sign In -> LoginPage returns cleanly with email intact.
        await tester.tap(find.byTooltip('Back to Sign In'));
        await tester.pumpAndSettle();
        expect(opacityOf(find.byType(LoginPage)), 1.0);
        expect(find.text('android@example.com'), findsOneWidget);

        // Push Create Account -> also uses CustomTransitionPage fade.
        router.push(AppRoutes.register);
        await tester.pumpAndSettle();
        expect(registerPageBuilt, isA<CustomTransitionPage<void>>());
        expect(registerPageBuilt, isNot(isA<MaterialPage<void>>()));
        expect(find.text('Create Account'), findsWidgets);
        // LoginPage stays mounted (invisible) beneath the pushed route.
        expect(find.byType(AndroidGoogleAuthButton), findsWidgets);
      },
    );

    testWidgets(
      'buildRootShellRoutePage uses simple fade on Android (Main App <-> Sign Out -> Login) and keeps NoTransitionPage on iOS 26/27',
      (tester) async {
        // 1. iOS 26/27 keeps NoTransitionPage untouched.
        PlatformLiquidGlass.isIosNativeOverride = true;
        Page<void>? iosPage;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light().copyWith(platform: TargetPlatform.iOS),
            home: Builder(
              builder: (ctx) {
                iosPage = buildRootShellRoutePage(
                  context: ctx,
                  key: const ValueKey('ios_root'),
                  child: const SizedBox.shrink(),
                );
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        expect(iosPage, isA<NoTransitionPage<void>>());

        // 2. Android uses smooth CustomTransitionPage fade for Main App -> Login.
        PlatformLiquidGlass.isIosNativeOverride = false;
        final isSignedIn = ValueNotifier<bool>(true);
        addTearDown(isSignedIn.dispose);

        Page<void>? loginShellPage;
        Page<void>? mainShellPage;

        final router = GoRouter(
          initialLocation: '/main',
          refreshListenable: isSignedIn,
          redirect: (_, state) =>
              isSignedIn.value ? '/main' : '/login',
          routes: [
            GoRoute(
              path: '/main',
              pageBuilder: (context, state) {
                mainShellPage = buildRootShellRoutePage(
                  context: context,
                  key: state.pageKey,
                  child: const Scaffold(body: Center(child: Text('Main App'))),
                );
                return mainShellPage!;
              },
            ),
            GoRoute(
              path: '/login',
              pageBuilder: (context, state) {
                loginShellPage = buildRootShellRoutePage(
                  context: context,
                  key: state.pageKey,
                  child: const Scaffold(body: Center(child: Text('Login Page'))),
                );
                return loginShellPage!;
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            theme: _androidTheme(),
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();
        expect(mainShellPage, isA<CustomTransitionPage<void>>());
        expect(find.text('Main App'), findsOneWidget);

        // Simulate Sign Out -> Login redirect.
        isSignedIn.value = false;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));

        expect(loginShellPage, isA<CustomTransitionPage<void>>());
        final loginFade = tester.widget<FadeTransition>(
          find
              .ancestor(
                of: find.text('Login Page'),
                matching: find.byType(FadeTransition),
              )
              .first,
        );
        expect(loginFade.opacity.value, greaterThan(0.0));
        expect(loginFade.opacity.value, lessThan(1.0));

        await tester.pumpAndSettle();
        expect(find.text('Login Page'), findsOneWidget);
        expect(find.text('Main App'), findsNothing);
      },
    );
  });
}
