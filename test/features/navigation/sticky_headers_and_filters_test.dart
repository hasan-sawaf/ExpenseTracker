import 'dart:async';

import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/platform/ui/android/android_bottom_nav_bar.dart';
import 'package:expense_tracker/core/platform/ui/ios/ios_bottom_nav_bar.dart';
import 'package:expense_tracker/core/security/secure_storage_service.dart';
import 'package:expense_tracker/core/session/account_session_coordinator.dart';
import 'package:expense_tracker/core/storage/account_hive_storage.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/views/add_entry_page.dart';
import 'package:expense_tracker/features/auth/data/firebase_auth_service.dart';
import 'package:expense_tracker/features/auth/domain/entities/app_user.dart';
import 'package:expense_tracker/features/auth/presentation/controllers/auth_controller.dart';
import 'package:expense_tracker/features/conversions/presentation/views/exchanges_page.dart';
import 'package:expense_tracker/features/navigation/presentation/views/app_shell_view.dart';
import 'package:expense_tracker/features/overview/presentation/controllers/overview_controller.dart';
import 'package:expense_tracker/features/overview/presentation/views/overview_page.dart';
import 'package:expense_tracker/features/profile/presentation/views/profile_page.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/views/transactions_page.dart';
import 'package:expense_tracker/features/transaction_history/presentation/widgets/transaction_filters_sheet.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:expense_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/compute_monthly_summary_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/filter_transactions_usecase.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/validate_transaction_usecase.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_localizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestSettingsRepo implements SettingsRepository {
  AppSettings _settings = const AppSettings();

  @override
  AppSettings loadSettings({String? uid}) => _settings;

  @override
  Future<void> saveBalanceCurrency(CurrencyCode currency, {String? uid}) async {
    _settings = _settings.copyWith(balanceCurrency: currency);
  }

  @override
  Future<void> saveCachedLiveRate(
    LiveExchangeRateEntity rate, {
    String? uid,
  }) async {
    _settings = _settings.copyWith(cachedLiveRate: () => rate);
  }

  @override
  Future<void> saveDailyRate(double rate, {String? uid}) async {
    _settings = _settings.copyWith(dailyRate: rate);
  }

  @override
  Future<void> saveManualDailyRate(double rate, {String? uid}) async {
    _settings = _settings.copyWith(manualDailyRate: rate);
  }

  @override
  Future<void> saveExchangeRateMode(
    ExchangeRateMode mode, {
    String? uid,
  }) async {
    _settings = _settings.copyWith(exchangeRateMode: mode);
  }

  @override
  Future<void> saveLiveFeedSource(
    ExchangeRateFeedSource source, {
    String? uid,
  }) async {
    _settings = _settings.copyWith(liveFeedSource: source);
  }

  @override
  Future<void> saveLocale(Locale locale) async {
    _settings = _settings.copyWith(locale: locale);
  }

  @override
  Future<void> saveSypDenomination(
    SypDenomination unit, {
    String? uid,
  }) async {
    _settings = _settings.copyWith(sypDenomination: unit);
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
  }
}

class _TestTxRepo implements TransactionRepository {
  final List<TransactionEntity> seed = [];

  @override
  Future<TransactionEntity> addIncomeConversion({
    required String transactionId,
    required ConversionEntity conversion,
  }) =>
      throw UnimplementedError();

  @override
  Future<TransactionEntity> createTransaction(TransactionEntity transaction) =>
      throw UnimplementedError();

  @override
  Future<TransactionEntity> deleteIncomeConversion({
    required String transactionId,
    required String conversionId,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteTransaction(String id) => throw UnimplementedError();

  @override
  Future<List<TransactionEntity>> getTransactions() async =>
      List<TransactionEntity>.of(seed);

  @override
  Future<TransactionEntity> updateTransaction(TransactionEntity transaction) =>
      throw UnimplementedError();

  @override
  Stream<List<TransactionEntity>> watchTransactions() => Stream.value(seed);

  @override
  Stream<List<TransactionEntity>> watchTransactionsInRange({
    required DateTime startInclusive,
    required DateTime endExclusive,
  }) =>
      Stream.value(seed);
}

Future<({TransactionsController txCtrl, OverviewController overviewCtrl})>
    _setupControllers(
  WidgetTester tester, {
  List<TransactionEntity> initialItems = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final secure = SecureStorageService();
  final connectivity = ConnectivityMonitor(
    overrideStream: const Stream<bool>.empty(),
    initialOnline: true,
    debounceDuration: Duration.zero,
  );
  await connectivity.initialize();

  final storage = AccountHiveStorage(
    secureStorage: secure,
    legacyPrefs: prefs,
  );
  final syncEngine = Get.put<OfflineSyncEngine>(
    OfflineSyncEngine(
      storage: storage,
      connectivity: connectivity,
      observeLifecycle: false,
    ),
  );
  final coordinator = AccountSessionCoordinator(
    storage: storage,
    syncEngine: syncEngine,
  );
  final authService = FirebaseAuthService(
    secureStorage: secure,
    prefs: prefs,
  );
  final authCtrl = Get.put<AuthController>(
    AuthController(
      authService: authService,
      prefs: prefs,
      sessionCoordinator: coordinator,
    ),
  );
  authCtrl.user.value = const AppUser(
    uid: 'test-uid',
    email: 'tester@example.com',
    displayName: 'Test User',
    isCloudAccount: false,
  );

  final settingsCtrl = Get.put<AppSettingsController>(
    AppSettingsController(
      repository: _TestSettingsRepo(),
      connectivityMonitor: connectivity,
    ),
  );
  final txRepo = _TestTxRepo()..seed.addAll(initialItems);
  const validator = ValidateTransactionUseCase();
  double rate() => settingsCtrl.dailyRate;

  final overviewCtrl = Get.put<OverviewController>(
    OverviewController(
      watchTransactions: WatchTransactionsUseCase(txRepo),
      watchTransactionsInRange: WatchTransactionsInRangeUseCase(txRepo),
      computeMonthlySummary: const ComputeMonthlySummaryUseCase(),
      authController: authCtrl,
      settingsController: settingsCtrl,
    ),
  );

  final txCtrl = Get.put<TransactionsController>(
    TransactionsController(
      watchTransactions: WatchTransactionsUseCase(txRepo),
      filterTransactions: const FilterTransactionsUseCase(),
      deleteTransaction: DeleteTransactionUseCase(
        txRepo,
        validator: validator,
        currentRate: rate,
      ),
      deleteIncomeConversion: DeleteIncomeConversionUseCase(txRepo),
      authController: authCtrl,
      settingsController: settingsCtrl,
    ),
  );
  txCtrl.attachForUser('test-uid', 1);

  final formCtrl = Get.put<TransactionFormController>(
    TransactionFormController(
      createTransaction: CreateTransactionUseCase(
        txRepo,
        validator,
        currentRate: rate,
      ),
      updateTransaction: UpdateTransactionUseCase(
        txRepo,
        validator,
        currentRate: rate,
      ),
      settingsController: settingsCtrl,
      transactionsController: txCtrl,
    ),
  );

  addTearDown(() async {
    Get.reset();
    formCtrl.onClose();
    txCtrl.onClose();
    overviewCtrl.onClose();
    authCtrl.onClose();
    syncEngine.onClose();
    connectivity.onClose();
    await storage.dispose();
  });

  return (txCtrl: txCtrl, overviewCtrl: overviewCtrl);
}

Widget _wrapPage(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    themeAnimationDuration: Duration.zero,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
      // ignore: deprecated_member_use
      flutter_localizations.GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SizedBox(
        width: 430,
        height: 680,
        child: child,
      ),
    ),
  );
}

List<TransactionEntity> _buildSampleTransactions() {
  final now = DateTime.now().toUtc();
  final list = <TransactionEntity>[];
  for (var i = 0; i < 12; i++) {
    final isUsdInc = i % 2 == 0;
    list.add(
      TransactionEntity(
        id: 'tx_$i',
        title: isUsdInc ? 'Salary $i' : 'Coffee & Market $i',
        type: isUsdInc ? TransactionType.income : TransactionType.expense,
        category: isUsdInc ? TransactionCategory.salary : null,
        amount: isUsdInc ? 500 : 25,
        currency: CurrencyCode.usd,
        date: now.subtract(Duration(days: i)),
        createdAt: now.subtract(Duration(days: i)),
      ),
    );
  }
  return list;
}

void main() {
  tearDown(() => PlatformLiquidGlass.isIosNativeOverride = null);

  testWidgets(
      'OverviewPage pins period scope & Month navigator header while scrolling Net Balance and charts',
      (tester) async {
    PlatformLiquidGlass.isIosNativeOverride = false;
    final ctx = await _setupControllers(tester);
    final items = _buildSampleTransactions();
    ctx.overviewCtrl.summary.value = const ComputeMonthlySummaryUseCase()(
      transactions: items,
      year: DateTime.now().toUtc().year,
      month: DateTime.now().toUtc().month,
      currentRate: 15000,
    );

    await tester.pumpWidget(_wrapPage(const OverviewPage()));
    await tester.pumpAndSettle();

    final fixedHeader = find.byKey(const ValueKey('overview_fixed_header'));
    final scrollableBody =
        find.byKey(const ValueKey('overview_scrollable_body'));
    expect(fixedHeader, findsOneWidget);
    expect(scrollableBody, findsOneWidget);

    final initialHeaderTop = tester.getTopLeft(fixedHeader).dy;
    final listView = tester.widget<ListView>(scrollableBody);
    expect(listView, isNotNull);

    await tester.drag(scrollableBody, const Offset(0, -280));
    await tester.pumpAndSettle();

    // Header remains fixed at exact same Y while Net Balance card scrolled up.
    expect(tester.getTopLeft(fixedHeader).dy, initialHeaderTop);
    final scrollableState = tester.state<ScrollableState>(
      find.descendant(of: scrollableBody, matching: find.byType(Scrollable)),
    );
    expect(scrollableState.position.pixels, greaterThan(100));
  });

  testWidgets(
      'ExchangesPage scrolls USD -> SYP summary card up while pinning (All | Available | Completed) switch at top',
      (tester) async {
    PlatformLiquidGlass.isIosNativeOverride = false;
    await _setupControllers(
      tester,
      initialItems: _buildSampleTransactions(),
    );

    await tester.pumpWidget(_wrapPage(const ExchangesPage()));
    await tester.pumpAndSettle();

    final scrollFinder = find.byKey(const ValueKey('exchanges_scroll_view'));
    final summaryCard = find.byKey(const ValueKey('exchanges_summary_card'));
    final pinnedBar = find.byKey(const ValueKey('exchanges_pinned_filter_bar'));

    expect(summaryCard, findsOneWidget);
    expect(pinnedBar, findsOneWidget);
    final initialSummaryTop = tester.getTopLeft(summaryCard).dy;
    final initialPinnedTop = tester.getTopLeft(pinnedBar).dy;
    expect(initialPinnedTop, greaterThan(initialSummaryTop));

    await tester.drag(scrollFinder, const Offset(0, -320));
    await tester.pumpAndSettle();

    // Summary card scrolled away above viewport, while filter switch pinned near y=0.
    expect(pinnedBar, findsOneWidget);
    expect(tester.getTopLeft(pinnedBar).dy, lessThanOrEqualTo(12));
    if (summaryCard.evaluate().isNotEmpty) {
      expect(tester.getTopLeft(summaryCard).dy, lessThan(0));
    }

    // Android: Exchange pinned switch (All | Available | Completed) uses a
    // frosted BackdropFilter glass track like the bottom navigation bar.
    expect(
      find.descendant(
        of: pinnedBar,
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );

    // Other switch controls (e.g. Overview's period switch) remain unchanged.
    await tester.pumpWidget(_wrapPage(const OverviewPage()));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('overview_fixed_header')),
        matching: find.byType(BackdropFilter),
      ),
      findsNothing,
    );
  });

  testWidgets(
      'TransactionsPage fixes search, type pills, and (Income | Spent | Net) header so only history cards scroll',
      (tester) async {
    PlatformLiquidGlass.isIosNativeOverride = false;
    final ctx = await _setupControllers(
      tester,
      initialItems: _buildSampleTransactions(),
    );
    ctx.txCtrl.setTypeFilter(null);

    await tester.pumpWidget(_wrapPage(const TransactionsPage()));
    await tester.pumpAndSettle();

    final fixedHeader = find.byKey(const ValueKey('transactions_fixed_header'));
    final scrollableCards =
        find.byKey(const ValueKey('transactions_scrollable_cards'));

    expect(fixedHeader, findsOneWidget);
    expect(scrollableCards, findsOneWidget);

    final initialHeaderTop = tester.getTopLeft(fixedHeader).dy;

    await tester.drag(scrollableCards, const Offset(0, -260));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(fixedHeader).dy, initialHeaderTop);
    final scrollableState = tester.state<ScrollableState>(
      find.descendant(of: scrollableCards, matching: find.byType(Scrollable)),
    );
    expect(scrollableState.position.pixels, greaterThan(100));
  });

  testWidgets(
      'TransactionFiltersSheet keeps Income Sources buttons visible and unclickable when Expense is selected',
      (tester) async {
    PlatformLiquidGlass.isIosNativeOverride = false;
    final ctx = await _setupControllers(tester);
    ctx.txCtrl.allTransactions.assignAll(_buildSampleTransactions());
    ctx.txCtrl.setTypeFilter(null);

    await tester.pumpWidget(_wrapPage(const TransactionFiltersSheet()));
    await tester.pumpAndSettle();

    final section =
        find.byKey(const ValueKey('filters_income_sources_section'));
    final allCatBtn = find.byKey(const ValueKey('filter_income_cat_all'));
    final salaryBtn = find.byKey(const ValueKey('filter_income_cat_salary'));
    final giftBtn = find.byKey(const ValueKey('filter_income_cat_gift'));
    final otherBtn = find.byKey(const ValueKey('filter_income_cat_other'));

    expect(section, findsOneWidget);
    expect(allCatBtn, findsOneWidget);
    expect(salaryBtn, findsOneWidget);
    expect(giftBtn, findsOneWidget);
    expect(otherBtn, findsOneWidget);

    // Selecting Salary works while type is All.
    await tester.ensureVisible(salaryBtn);
    await tester.tap(salaryBtn);
    await tester.pumpAndSettle();
    expect(ctx.txCtrl.filter.value.categories, {TransactionCategory.salary});

    // Switch Type to Expense -> Income Sources remain visible, stale category clears,
    // and tapping Income Source pills does nothing.
    ctx.txCtrl.setTypeFilter(TransactionType.expense);
    await tester.pumpAndSettle();

    expect(section, findsOneWidget);
    expect(allCatBtn, findsOneWidget);
    expect(salaryBtn, findsOneWidget);
    expect(giftBtn, findsOneWidget);
    expect(otherBtn, findsOneWidget);
    expect(ctx.txCtrl.filter.value.categories, isEmpty);

    await tester.ensureVisible(giftBtn);
    await tester.tap(giftBtn, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(ctx.txCtrl.filter.value.categories, isEmpty);

    // Switch back to Income -> Income Sources become clickable again.
    ctx.txCtrl.setTypeFilter(TransactionType.income);
    await tester.pumpAndSettle();
    await tester.tap(giftBtn);
    await tester.pumpAndSettle();
    expect(ctx.txCtrl.filter.value.categories, {TransactionCategory.gift});
  });

  testWidgets(
      'Re-tapping active tab on AndroidBottomNavBar scrolls Overview, Exchange, and History back to top',
      (tester) async {
    PlatformLiquidGlass.isIosNativeOverride = false;
    final items = _buildSampleTransactions();
    final ctx = await _setupControllers(tester, initialItems: items);
    ctx.overviewCtrl.summary.value = const ComputeMonthlySummaryUseCase()(
      transactions: items,
      year: DateTime.now().toUtc().year,
      month: DateTime.now().toUtc().month,
      currentRate: 15000,
    );

    final router = GoRouter(
      initialLocation: '/overview',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              AppShellView(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/overview',
                  builder: (_, _) => const OverviewPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/add',
                  builder: (_, _) => const AddEntryPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/exchanges',
                  builder: (_, _) => const ExchangesPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/transactions',
                  builder: (_, _) => const TransactionsPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (_, _) => const ProfilePage(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    tester.view.physicalSize = const Size(430, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        themeAnimationDuration: Duration.zero,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
          // ignore: deprecated_member_use
          flutter_localizations.GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    Future<double> scrollOffsetOf(Finder parent) async {
      final state = tester.state<ScrollableState>(
        find.descendant(of: parent, matching: find.byType(Scrollable)),
      );
      return state.position.pixels;
    }

    // 1. Overview scroll down -> re-tap Overview tab in AndroidBottomNavBar -> scrolls to 0
    final overviewScroll = find.byKey(const ValueKey('overview_scrollable_body'));
    await tester.drag(overviewScroll, const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(await scrollOffsetOf(overviewScroll), greaterThan(120));

    await tester.tap(
      find.descendant(
        of: find.byType(AndroidBottomNavBar),
        matching: find.text('Overview'),
      ),
    );
    await tester.pumpAndSettle();
    expect(await scrollOffsetOf(overviewScroll), 0.0);

    // 2. Switch to Exchange -> scroll down -> re-tap Exchange tab -> scrolls to 0
    await tester.tap(
      find.descendant(
        of: find.byType(AndroidBottomNavBar),
        matching: find.text('Exchange'),
      ),
    );
    await tester.pumpAndSettle();
    final exchangeScroll = find.byKey(const ValueKey('exchanges_scroll_view'));
    await tester.drag(exchangeScroll, const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(await scrollOffsetOf(exchangeScroll), greaterThan(120));

    await tester.tap(
      find.descendant(
        of: find.byType(AndroidBottomNavBar),
        matching: find.text('Exchange'),
      ),
    );
    await tester.pumpAndSettle();
    expect(await scrollOffsetOf(exchangeScroll), 0.0);

    // 3. Switch to History -> scroll down -> re-tap History tab -> scrolls to 0
    await tester.tap(
      find.descendant(
        of: find.byType(AndroidBottomNavBar),
        matching: find.text('History'),
      ),
    );
    await tester.pumpAndSettle();
    final historyScroll =
        find.byKey(const ValueKey('transactions_scrollable_cards'));
    await tester.drag(historyScroll, const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(await scrollOffsetOf(historyScroll), greaterThan(120));

    await tester.tap(
      find.descendant(
        of: find.byType(AndroidBottomNavBar),
        matching: find.text('History'),
      ),
    );
    await tester.pumpAndSettle();
    expect(await scrollOffsetOf(historyScroll), 0.0);
  });

  testWidgets(
      'Re-tapping active tab via native iOS IosBottomNavBar channel scrolls Overview, Exchange, and History back to top',
      (tester) async {
    PlatformLiquidGlass.isIosNativeOverride = true;
    final items = _buildSampleTransactions();
    final ctx = await _setupControllers(tester, initialItems: items);
    ctx.overviewCtrl.summary.value = const ComputeMonthlySummaryUseCase()(
      transactions: items,
      year: DateTime.now().toUtc().year,
      month: DateTime.now().toUtc().month,
      currentRate: 15000,
    );

    final router = GoRouter(
      initialLocation: '/overview',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              AppShellView(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/overview',
                  builder: (_, _) => const OverviewPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/add',
                  builder: (_, _) => const AddEntryPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/exchanges',
                  builder: (_, _) => const ExchangesPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/transactions',
                  builder: (_, _) => const TransactionsPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (_, _) => const ProfilePage(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    tester.view.physicalSize = const Size(430, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        themeAnimationDuration: Duration.zero,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
          // ignore: deprecated_member_use
          flutter_localizations.GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(IosBottomNavBar), findsOneWidget);

    Future<void> simulateIosNativeRetap(int displayIndex) async {
      final bytes = const StandardMethodCodec().encodeMethodCall(
        MethodCall('tabTapped', {'index': displayIndex}),
      );
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'com.expensetracker/native_tab_bar',
        bytes,
        (_) {},
      );
      await tester.pumpAndSettle();
    }

    Future<double> scrollOffsetOf(Finder parent) async {
      final state = tester.state<ScrollableState>(
        find.descendant(of: parent, matching: find.byType(Scrollable)),
      );
      return state.position.pixels;
    }

    // Overview scroll & native iOS tabTapped re-tap
    final overviewScroll = find.byKey(const ValueKey('overview_scrollable_body'));
    await tester.drag(overviewScroll, const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(await scrollOffsetOf(overviewScroll), greaterThan(120));

    await simulateIosNativeRetap(0);
    expect(await scrollOffsetOf(overviewScroll), 0.0);

    // Switch to Exchange via router -> scroll & re-tap index 2 -> scrolls to 0
    router.go('/exchanges');
    await tester.pumpAndSettle();
    final exchangeScroll = find.byKey(const ValueKey('exchanges_scroll_view'));
    await tester.drag(exchangeScroll, const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(await scrollOffsetOf(exchangeScroll), greaterThan(120));

    await simulateIosNativeRetap(2);
    expect(await scrollOffsetOf(exchangeScroll), 0.0);

    // Switch to History -> scroll & re-tap index 3 -> scrolls to 0
    router.go('/transactions');
    await tester.pumpAndSettle();
    final historyScroll =
        find.byKey(const ValueKey('transactions_scrollable_cards'));
    await tester.drag(historyScroll, const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(await scrollOffsetOf(historyScroll), greaterThan(120));

    await simulateIosNativeRetap(3);
    expect(await scrollOffsetOf(historyScroll), 0.0);
  });

  testWidgets(
      'Overview opens on All Time and shows Current USD / Current SYP ONLY in All Time (Android & iOS)',
      (tester) async {
    Future<void> verifyPlatform({required bool isIos}) async {
      PlatformLiquidGlass.isIosNativeOverride = isIos;
      final txs = <TransactionEntity>[
        TransactionEntity(
          id: 'nov-inc',
          type: TransactionType.income,
          category: TransactionCategory.salary,
          amount: 16350000, // 163,500 New SYP stored canonically in Old SYP
          currency: CurrencyCode.syp,
          date: DateTime.utc(2026, 11, 15),
        ),
        TransactionEntity(
          id: 'dec-exp',
          title: 'Rent',
          type: TransactionType.expense,
          amount: 7000000, // 70,000 New SYP stored canonically in Old SYP
          currency: CurrencyCode.syp,
          date: DateTime.utc(2026, 12, 5),
        ),
      ];

      final ctx = await _setupControllers(tester, initialItems: txs);
      final settingsCtrl = Get.find<AppSettingsController>();
      await settingsCtrl.setSypDenomination(SypDenomination.newSyp);
      await settingsCtrl.setBalanceCurrency(CurrencyCode.syp);

      // Default scope on startup must be All Time.
      expect(ctx.overviewCtrl.scope.value, BalancePeriodScope.allTime);
      ctx.overviewCtrl.attachForUser('test-uid', 1);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light().copyWith(
            platform: isIos ? TargetPlatform.iOS : TargetPlatform.android,
          ),
          themeAnimationDuration: Duration.zero,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
            // ignore: deprecated_member_use
            flutter_localizations.GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SizedBox(
              width: 430,
              height: 780,
              child: OverviewPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final balancesRowFinder =
          find.byKey(const ValueKey('overview_current_balances_row'));

      // 1. All Time (default): Current USD & Current SYP ARE displayed (93,500 SYP),
      //    and the "Combined at 1$ = ..." rate caption is absent.
      expect(ctx.overviewCtrl.scope.value, BalancePeriodScope.allTime);
      expect(balancesRowFinder, findsOneWidget);
      expect(find.text('Current USD'), findsOneWidget);
      expect(find.text('Current SYP'), findsOneWidget);
      expect(find.text('93,500 SYP'), findsOneWidget);
      expect(find.textContaining('Combined at'), findsNothing);

      // 2. Month scope (Dec 2026): shows -70,000 Net Balance, hides Current USD / Current SYP.
      ctx.overviewCtrl.selectMonth(2026, 12);
      ctx.overviewCtrl.setScope(BalancePeriodScope.month);
      await tester.pumpAndSettle();
      expect(balancesRowFinder, findsNothing);
      expect(find.text('Current USD'), findsNothing);
      expect(find.text('Current SYP'), findsNothing);
      expect(find.textContaining('70,000 SYP'), findsWidgets);

      // 3. November 2026: shows 163,500 Net Balance, hides Current USD / Current SYP.
      ctx.overviewCtrl.selectMonth(2026, 11);
      await tester.pumpAndSettle();
      expect(balancesRowFinder, findsNothing);
      expect(find.text('Current USD'), findsNothing);
      expect(find.text('Current SYP'), findsNothing);
      expect(find.textContaining('163,500 SYP'), findsWidgets);

      // 4. Year scope (2026): hides Current USD / Current SYP.
      ctx.overviewCtrl.selectYear(2026);
      ctx.overviewCtrl.setScope(BalancePeriodScope.year);
      await tester.pumpAndSettle();
      expect(balancesRowFinder, findsNothing);
      expect(find.text('Current USD'), findsNothing);
      expect(find.text('Current SYP'), findsNothing);

      // 5. Return to All Time: restores Current USD & Current SYP.
      ctx.overviewCtrl.setScope(BalancePeriodScope.allTime);
      await tester.pumpAndSettle();
      expect(balancesRowFinder, findsOneWidget);
      expect(find.text('Current USD'), findsOneWidget);
      expect(find.text('Current SYP'), findsOneWidget);

      // 6. Account reset restores default All Time scope.
      ctx.overviewCtrl.setScope(BalancePeriodScope.month);
      ctx.overviewCtrl.resetForAccountChange();
      expect(ctx.overviewCtrl.scope.value, BalancePeriodScope.allTime);

      // Tear down GetX registrations and global SYP denomination cleanly before running the second platform.
      await tester.pumpWidget(const SizedBox.shrink());
      AppFormatters.activeSypDenomination = SypDenomination.oldSyp;
      Get.reset();
    }

    await verifyPlatform(isIos: false);
    await verifyPlatform(isIos: true);
  });
}
