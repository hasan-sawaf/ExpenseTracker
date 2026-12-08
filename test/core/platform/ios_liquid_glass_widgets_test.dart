import 'dart:ui' as ui;

import 'package:cupertino_native/cupertino_native.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTheme, CupertinoThemeData;
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/native_backdrop_freeze.dart';
import 'package:expense_tracker/core/platform/native_glass_scope.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/sync/connectivity_monitor.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/native_liquid_glass_controls.dart';
import 'package:expense_tracker/core/widgets/navigation/app_adaptive_bottom_nav_bar.dart';
import 'package:expense_tracker/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:expense_tracker/features/auth/presentation/widgets/google_auth_section.dart';
import 'package:expense_tracker/features/overview/presentation/widgets/cash_flow_chart_card.dart';
import 'package:expense_tracker/features/settings/domain/entities/app_settings.dart';
import 'package:expense_tracker/features/settings/domain/entities/exchange_rate_entities.dart';
import 'package:expense_tracker/features/settings/domain/repositories/live_exchange_rate_repository.dart';
import 'package:expense_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:expense_tracker/features/settings/domain/usecases/fetch_live_exchange_rate_usecase.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/settings/presentation/widgets/exchange_rate_sheet.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
// Matches `cupertino_native`'s internal `flutter/cupertino.dart` dependency.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as flutter_cupertino;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapTestApp({
  required Widget child,
  TextDirection textDirection = TextDirection.ltr,
  ThemeMode themeMode = ThemeMode.light,
  String? fontFamily,
}) {
  final baseTheme = themeMode == ThemeMode.dark
      ? AppTheme.dark(isArabic: textDirection == TextDirection.rtl)
      : AppTheme.light(isArabic: textDirection == TextDirection.rtl);

  return MaterialApp(
    theme: baseTheme,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      flutter_cupertino.DefaultCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: flutter_cupertino.CupertinoTheme(
      data: flutter_cupertino.CupertinoThemeData(
        brightness: baseTheme.brightness,
        primaryColor: baseTheme.colorScheme.primary,
      ),
      child: CupertinoTheme(
        data: CupertinoThemeData(
          brightness: baseTheme.brightness,
          primaryColor: baseTheme.colorScheme.primary,
        ),
        child: Directionality(
          textDirection: textDirection,
          child: DefaultTextStyle.merge(
            style: TextStyle(fontFamily: fontFamily),
            child: Scaffold(body: Center(child: child)),
          ),
        ),
      ),
    ),
  );
}

void main() {
  tearDown(() {
    PlatformLiquidGlass.isIosNativeOverride = null;
    NativeBackdropFreeze.resetForTest();
  });

  group('PlatformLiquidGlass & NativeGlassScope lifecycle gate', () {
    testWidgets('mounts native controls ONLY on active branch and unmounts on hidden branch',
        (tester) async {
      PlatformLiquidGlass.isIosNativeOverride = true;

      await tester.pumpWidget(
        _wrapTestApp(
          child: ActiveBranchScope(
            activeIndex: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BranchNativeGlassHost(
                  branchIndex: 0,
                  child: AppGlassButton(
                    label: 'Active CTA',
                    onPressed: () {},
                  ),
                ),
                BranchNativeGlassHost(
                  branchIndex: 1,
                  child: AppGlassButton(
                    label: 'Hidden CTA',
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // Only the active branch (index 0) mounts NativeLiquidGlassButton
      final nativeButtons = tester
          .widgetList<NativeLiquidGlassButton>(
            find.byType(NativeLiquidGlassButton),
          )
          .toList();
      expect(nativeButtons.length, 1);
      expect(nativeButtons.first.label, 'Active CTA');
    });
  });

  group('AppAdaptiveBottomNavBar', () {
    const items = [
      AppBottomNavItem(
        label: 'Overview',
        icon: LucideIcons.house,
        sfSymbol: 'house',
      ),
      AppBottomNavItem(
        label: 'Add',
        icon: LucideIcons.circlePlus,
        sfSymbol: 'plus.circle',
      ),
      AppBottomNavItem(
        label: 'Exchange',
        icon: LucideIcons.arrowLeftRight,
        sfSymbol: 'arrow.left.arrow.right',
      ),
      AppBottomNavItem(
        label: 'History',
        icon: LucideIcons.receiptText,
        sfSymbol: 'clock',
      ),
      AppBottomNavItem(
        label: 'Profile',
        icon: LucideIcons.userRound,
        sfSymbol: 'person',
      ),
    ];

    testWidgets('renders CNTabBar on iOS 26+ in LTR and reverses cleanly in Arabic RTL',
        (tester) async {
      PlatformLiquidGlass.isIosNativeOverride = true;
      int? tappedLogical;

      await tester.pumpWidget(
        _wrapTestApp(
          textDirection: TextDirection.rtl,
          child: AppAdaptiveBottomNavBar(
            items: items,
            currentIndex: 0,
            onSelect: (idx) => tappedLogical = idx,
          ),
        ),
      );

      final tabBar = tester.widget<CNTabBar>(find.byType(CNTabBar));
      expect(tabBar.currentIndex, 4);
      expect(tabBar.items.first.label, 'Profile');
      expect(tabBar.items.last.label, 'Overview');

      tabBar.onTap(3);
      expect(tappedLogical, 1);
    });

    testWidgets('renders custom floating glass bar on Android / non-iOS-26 platforms',
        (tester) async {
      PlatformLiquidGlass.isIosNativeOverride = false;
      int? tapped;

      await tester.pumpWidget(
        _wrapTestApp(
          child: AppAdaptiveBottomNavBar(
            items: items,
            currentIndex: 0,
            onSelect: (idx) => tapped = idx,
          ),
        ),
      );

      expect(find.byType(CNTabBar), findsNothing);
      await tester.tap(find.text('Exchange'));
      expect(tapped, 2);
    });
  });

  group('GlassSegmentedControl (native iOS 26/27 & interactive fallback)', () {
    testWidgets('uses NativeLiquidGlassSegmentedControl on active iOS 26+ tab with directionLocked',
        (tester) async {
      PlatformLiquidGlass.isIosNativeOverride = true;
      CurrencyCode? selected;

      await tester.pumpWidget(
        _wrapTestApp(
          textDirection: TextDirection.rtl,
          child: GlassSegmentedControl<CurrencyCode>(
            compact: true,
            width: 140,
            directionLocked: true,
            selected: CurrencyCode.usd,
            onChanged: (v) => selected = v,
            segments: const [
              GlassSegment(value: CurrencyCode.usd, label: 'USD'),
              GlassSegment(value: CurrencyCode.syp, label: 'SYP'),
            ],
          ),
        ),
      );

      final nativeSeg = tester.widget<NativeLiquidGlassSegmentedControl>(
        find.byType(NativeLiquidGlassSegmentedControl),
      );
      expect(nativeSeg.labels, ['USD', 'SYP']);
      expect(nativeSeg.selectedIndex, 0);
      expect(nativeSeg.directionLocked, isTrue);

      nativeSeg.onValueChanged(1);
      expect(selected, CurrencyCode.syp);
    });

    testWidgets(
      'passes per-segment colors and mapped SF Symbols to NativeLiquidGlassSegmentedControl for smooth colored transitions',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;
        var selected = TransactionType.expense;

        await tester.pumpWidget(
          _wrapTestApp(
            child: GlassSegmentedControl<TransactionType>(
              expand: true,
              selected: selected,
              onChanged: (v) => selected = v,
              segments: const [
                GlassSegment(
                  value: TransactionType.expense,
                  label: 'Expense',
                  icon: LucideIcons.arrowDownLeft,
                  activeColor: Color(0xFFE11D48),
                ),
                GlassSegment(
                  value: TransactionType.income,
                  label: 'Income',
                  icon: LucideIcons.arrowUpRight,
                  activeColor: Color(0xFF10B981),
                ),
              ],
            ),
          ),
        );

        final nativeSeg = tester.widget<NativeLiquidGlassSegmentedControl>(
          find.byType(NativeLiquidGlassSegmentedControl),
        );
        expect(nativeSeg.labels, ['Expense', 'Income']);
        expect(nativeSeg.sfSymbols, ['arrow.down.left', 'arrow.up.right']);
        expect(nativeSeg.segmentTints, [
          const Color(0xFFE11D48),
          const Color(0xFF10B981),
        ]);
        expect(nativeSeg.selectedIndex, 0);

        nativeSeg.onValueChanged(1);
        expect(selected, TransactionType.income);
      },
    );

    testWidgets('fallback supports interactive drag-hold-and-slide on Android / inactive tabs',
        (tester) async {
      PlatformLiquidGlass.isIosNativeOverride = false;
      var selected = CurrencyCode.usd;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrapTestApp(
              child: GlassSegmentedControl<CurrencyCode>(
                compact: true,
                width: 160,
                directionLocked: true,
                selected: selected,
                onChanged: (v) => setState(() => selected = v),
                segments: const [
                  GlassSegment(value: CurrencyCode.usd, label: 'USD'),
                  GlassSegment(value: CurrencyCode.syp, label: 'SYP'),
                ],
              ),
            );
          },
        ),
      );

      expect(find.byType(NativeLiquidGlassSegmentedControl), findsNothing);
      final usdCenter = tester.getCenter(find.text('USD'));
      final sypCenter = tester.getCenter(find.text('SYP'));
      await tester.dragFrom(usdCenter, Offset(sypCenter.dx - usdCenter.dx, 0));
      await tester.pumpAndSettle();
      expect(selected, CurrencyCode.syp);
    });
  });

  group('AppGlassButton & AppGlassIconButton native iOS 26/27 mapping', () {
    testWidgets('passes SF Symbol, exact fontSize, and isLoading to NativeLiquidGlassButton',
        (tester) async {
      PlatformLiquidGlass.isIosNativeOverride = true;
      var pressed = 0;

      await tester.pumpWidget(
        _wrapTestApp(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppGlassButton(
                label: 'Save Expense',
                icon: LucideIcons.check,
                fontSize: 15.5,
                onPressed: () => pressed++,
              ),
              AppGlassButton(
                label: 'Loading',
                isLoading: true,
                onPressed: () => pressed++,
              ),
              AppGlassIconButton(
                icon: LucideIcons.sun,
                sfSymbol: 'sun.max',
                size: 40,
                onPressed: () => pressed++,
              ),
            ],
          ),
        ),
      );

      final nativeButtons = tester
          .widgetList<NativeLiquidGlassButton>(
            find.byType(NativeLiquidGlassButton),
          )
          .toList();
      expect(nativeButtons.length, 3);
      expect(nativeButtons[0].sfSymbol, 'checkmark');
      expect(nativeButtons[0].fontSize, 15.5);
      expect(nativeButtons[0].isIconOnly, isFalse);
      expect(nativeButtons[1].isLoading, isTrue);
      expect(nativeButtons[2].isIconOnly, isTrue);
      expect(nativeButtons[2].sfSymbol, 'sun.max');
      expect(nativeButtons[2].fixedWidth, 40);

      nativeButtons[0].onPressed?.call();
      nativeButtons[2].onPressed?.call();
      expect(pressed, 2);
    });
  });

  group('GlassTextField application font & GlassSheetSurface clean iOS UI', () {
    testWidgets('GlassTextField label uses Plus Jakarta Sans (EN) and Cairo (AR)',
        (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        _wrapTestApp(
          textDirection: TextDirection.ltr,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GlassTextField(
              controller: ctrl,
              label: 'Email',
              hintText: 'you@example.com',
            ),
          ),
        ),
      );

      final enStyle = tester.widget<AnimatedDefaultTextStyle>(
        find.byType(AnimatedDefaultTextStyle).first,
      );
      expect(enStyle.style.fontFamily, contains('PlusJakartaSans'));

      await tester.pumpWidget(
        _wrapTestApp(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GlassTextField(
              controller: ctrl,
              label: 'البريد الإلكتروني',
              hintText: 'you@example.com',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final arStyle = tester.widget<AnimatedDefaultTextStyle>(
        find.byType(AnimatedDefaultTextStyle).first,
      );
      expect(arStyle.style.fontFamily, contains('Cairo'));
    });

    testWidgets(
        'GlassSheetSurface renders flush edge-to-edge bottom sheet with top grabber handle',
        (tester) async {
      PlatformLiquidGlass.isIosNativeOverride = true;
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapTestApp(
          child: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                showModalBottomSheet<void>(
                  context: ctx,
                  useRootNavigator: true,
                  useSafeArea: true,
                  isScrollControlled: true,
                  enableDrag: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const GlassSheetSurface(
                    child: Text('Clean iOS Sheet'),
                  ),
                );
              },
              child: const Text('Open Sheet'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.byType(SheetNativeGlassGate), findsOneWidget);
      // Standard top drag-handle rectangle must be present
      final handleFinder = find.byKey(const ValueKey('sheet_drag_handle'));
      expect(handleFinder, findsOneWidget);

      final decoratedBoxFinder = find
          .descendant(
            of: find.byType(GlassSheetSurface),
            matching: find.byType(DecoratedBox),
          )
          .first;
      final decoratedBox = tester.widget<DecoratedBox>(decoratedBoxFinder);
      final boxDec = decoratedBox.decoration as BoxDecoration;
      // Verified: ZERO harsh top border line & top-only rounded corners
      expect(boxDec.border, isNull);
      expect(
        boxDec.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(28)),
      );

      // Verified: flush edge-to-edge width and bottom docking (zero side/bottom gaps)
      final sheetRect = tester.getRect(decoratedBoxFinder);
      expect(sheetRect.left, 0.0);
      expect(sheetRect.right, 430.0);
      expect(sheetRect.bottom, 932.0);
    });

    testWidgets(
      'SheetNativeGlassGate keeps native iOS Liquid Glass mounted while slowly dragging down a modal sheet',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;

        await tester.pumpWidget(
          _wrapTestApp(
            child: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: ctx,
                    isScrollControlled: true,
                    enableDrag: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => GlassSheetSurface(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 60, child: Text('Detail Body')),
                          AppGlassButton(
                            label: 'Edit',
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        // Start a slow downward drag — sheet remains in native iOS Liquid Glass
        final sheetCenter = tester.getCenter(find.text('Detail Body'));
        final gesture = await tester.startGesture(sheetCenter);
        await gesture.moveBy(const Offset(0, 48));
        await tester.pump();
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        await gesture.moveBy(const Offset(0, 48));
        await tester.pump();
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        // Release to dismiss — still keeps native iOS Liquid Glass mid-dismiss
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'CashFlowChartCard renders full-width segmented switch on mobile so full labels fit',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;

        await tester.pumpWidget(
          _wrapTestApp(
            child: SizedBox(
              width: 380,
              child: CashFlowChartCard(
                summary: null,
                flowMode: CashFlowMode.daily,
                onFlowModeChanged: (_) {},
                balanceCurrency: CurrencyCode.usd,
                languageCode: 'en',
              ),
            ),
          ),
        );

        final seg = tester.widget<GlassSegmentedControl<CashFlowMode>>(
          find.byType(GlassSegmentedControl<CashFlowMode>),
        );
        expect(seg.expand, isTrue);
        expect(seg.segments.map((s) => s.label).toList(), [
          'Daily (This Month)',
          '6-Month Trend',
        ]);
      },
    );

    testWidgets(
      'StatefulShellRoute root modal bottom sheet immediately unmounts background branch native views',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;

        final router = GoRouter(
          initialLocation: '/overview',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (context, state, navigationShell) {
                final shellRoute = ModalRoute.of(context);
                final isCovered = shellRoute != null &&
                    !shellRoute.isCurrent &&
                    shellRoute.isActive;
                return ActiveBranchScope(
                  activeIndex: navigationShell.currentIndex,
                  isCoveredByModal: isCovered,
                  child: Scaffold(body: navigationShell),
                );
              },
              branches: [
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/overview',
                      builder: (context, state) => BranchNativeGlassHost(
                        branchIndex: 0,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GlassSegmentedControl<CurrencyCode>(
                              selected: CurrencyCode.usd,
                              onChanged: (_) {},
                              segments: const [
                                GlassSegment(
                                  value: CurrencyCode.usd,
                                  label: 'USD',
                                ),
                                GlassSegment(
                                  value: CurrencyCode.syp,
                                  label: 'SYP',
                                ),
                              ],
                            ),
                            AppGlassButton(
                              label: 'Open Rate Sheet',
                              onPressed: () {
                                showModalBottomSheet<void>(
                                  context: context,
                                  useRootNavigator: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (_) => GlassSheetSurface(
                                    child: AppGlassButton(
                                      label: 'Save Rate',
                                      onPressed: () {},
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        // Before opening modal: Overview branch's native segmented & button are mounted.
        expect(find.byType(NativeLiquidGlassSegmentedControl), findsOneWidget);
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        // Tap the button to open a root-navigator bottom sheet (like Today's Rate / Select Month).
        await tester.tap(find.text('Open Rate Sheet'));
        await tester.pumpAndSettle();

        // Background branch's native segmented control & button MUST be unmounted,
        // leaving ONLY the sheet's own 'Save Rate' NativeLiquidGlassButton!
        expect(find.byType(NativeLiquidGlassSegmentedControl), findsNothing);
        final sheetButtons = tester
            .widgetList<NativeLiquidGlassButton>(
              find.byType(NativeLiquidGlassButton),
            )
            .toList();
        expect(sheetButtons.length, 1);
        expect(sheetButtons.first.label, 'Save Rate');

        // Dismiss the sheet — Overview branch's native controls remount cleanly.
        router.routerDelegate.navigatorKey.currentState!.pop();
        await tester.pumpAndSettle();

        expect(find.byType(NativeLiquidGlassSegmentedControl), findsOneWidget);
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);
      },
    );

    testWidgets(
      'AppGlassButton(expand: false) keeps tight intrinsic width in fallback and plain links never mount UiKitView',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;

        await tester.pumpWidget(
          _wrapTestApp(
            child: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: AppGlassButton(
                      label: 'Forgot password?',
                      variant: AppGlassButtonVariant.plain,
                      expand: false,
                      height: 34,
                      onPressed: () {},
                    ),
                  ),
                  NativeGlassScope(
                    allowNativeViews: false,
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: AppGlassButton(
                        label: 'English',
                        variant: AppGlassButtonVariant.glass,
                        expand: false,
                        height: 38,
                        onPressed: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        // Plain inline text links never mount NativeLiquidGlassButton.
        expect(find.byType(NativeLiquidGlassButton), findsNothing);

        // Both expand:false buttons stay tightly sized (NEVER stretching to 360px
        // parent width — keeping "Forgot password?" pinned to centerEnd).
        final forgotSize = tester.getSize(
          find.widgetWithText(AppGlassButton, 'Forgot password?'),
        );
        final langSize = tester.getSize(
          find.widgetWithText(AppGlassButton, 'English'),
        );
        expect(forgotSize.width, lessThan(320));
        expect(langSize.width, lessThan(200));
      },
    );

    testWidgets(
      'NativeGlassScope(ignoreRouteCover: true) keeps header pill native while modal sheet is open',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;

        await tester.pumpWidget(
          _wrapTestApp(
            child: Builder(
              builder: (ctx) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NativeGlassScope(
                    allowNativeViews: true,
                    ignoreRouteCover: true,
                    child: AppGlassButton(
                      label: r'1$ = 15,000',
                      variant: AppGlassButtonVariant.glass,
                      expand: false,
                      onPressed: () {},
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      showModalBottomSheet<void>(
                        context: ctx,
                        backgroundColor: Colors.transparent,
                        builder: (_) => const GlassSheetSurface(
                          child: Text('Modal Open'),
                        ),
                      );
                    },
                    child: const Text('Open Modal'),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        await tester.tap(find.text('Open Modal'));
        await tester.pumpAndSettle();

        // Top-header rate pill remains in native iOS 26/27 Liquid Glass.
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);
      },
    );

    testWidgets(
      'Frozen backdrop unmounts CNTabBar, header pill, and branch native views without resetting shell state',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;

        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, 2, 2),
          Paint()..color = const Color(0xFF0F172A),
        );
        final picture = recorder.endRecording();
        final dummyImg = await picture.toImage(2, 2);
        picture.dispose();

        var initStateCount = 0;

        await tester.pumpWidget(
          _wrapTestApp(
            child: ValueListenableBuilder<ui.Image?>(
              valueListenable: NativeBackdropFreeze.snapshot,
              builder: (context, frozenImage, _) {
                final hasFrozen = frozenImage != null;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ActiveBranchScope(
                      activeIndex: 0,
                      isCoveredByModal: hasFrozen,
                      child: Column(
                        children: [
                          NativeGlassScope(
                            allowNativeViews: !hasFrozen,
                            child: AppGlassButton(
                              label: r'1$ = 15,400',
                              variant: AppGlassButtonVariant.glass,
                              expand: false,
                              onPressed: () {},
                            ),
                          ),
                          Expanded(
                            child: BranchNativeGlassHost(
                              branchIndex: 0,
                              child: _InitCountProbe(
                                onInit: () => initStateCount++,
                                child: AppGlassButton(
                                  label: 'Branch Action',
                                  onPressed: () {},
                                ),
                              ),
                            ),
                          ),
                          if (!hasFrozen)
                            AppAdaptiveBottomNavBar(
                              items: const [
                                AppBottomNavItem(
                                  label: 'Overview',
                                  icon: LucideIcons.house,
                                  sfSymbol: 'house',
                                ),
                                AppBottomNavItem(
                                  label: 'Profile',
                                  icon: LucideIcons.userRound,
                                  sfSymbol: 'person',
                                ),
                              ],
                              currentIndex: 0,
                              onSelect: (_) {},
                            ),
                        ],
                      ),
                    ),
                    if (hasFrozen)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: RawImage(image: frozenImage, fit: BoxFit.fill),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );

        expect(initStateCount, 1);
        expect(find.byType(CNTabBar), findsOneWidget);
        expect(find.byType(NativeLiquidGlassButton), findsNWidgets(2));
        expect(find.byType(RawImage), findsNothing);

        // Activate frozen backdrop -> ALL background native views unmount,
        // RawImage paints the pixel-exact backdrop, and liveShell State persists.
        NativeBackdropFreeze.snapshot.value = dummyImg;
        await tester.pump();

        expect(initStateCount, 1);
        expect(find.byType(CNTabBar), findsNothing);
        expect(find.byType(NativeLiquidGlassButton), findsNothing);
        expect(find.byType(RawImage), findsOneWidget);

        // Release frozen backdrop -> live native views remount, State untouched.
        NativeBackdropFreeze.resetForTest();
        await tester.pump();

        expect(initStateCount, 1);
        expect(find.byType(CNTabBar), findsOneWidget);
        expect(find.byType(NativeLiquidGlassButton), findsNWidgets(2));
        expect(find.byType(RawImage), findsNothing);
      },
    );

    testWidgets(
      'Pushed route without PageTransitionNativeGlassGate stays native iOS Liquid Glass during push and pop',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;

        await tester.pumpWidget(
          _wrapTestApp(
            child: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  Navigator.of(ctx).push<void>(
                    MaterialPageRoute<void>(
                      builder: (routeCtx) => Scaffold(
                        body: Center(
                          child: AppGlassButton(
                            label: 'Send Reset Link',
                            onPressed: () => Navigator.of(routeCtx).pop(),
                          ),
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Go Reset'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Go Reset'));
        // Mid-push animation (50ms into transition): MUST already be native!
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        // Tap to pop — mid-pop animation (50ms into reverse): MUST stay native!
        await tester.tap(find.text('Send Reset Link'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'GlassPillButton mounts NativeLiquidGlassButton on iOS 26/27 (Filters & Exchange pills) and pure Flutter on Android',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;
        var taps = 0;

        await tester.pumpWidget(
          _wrapTestApp(
            child: Wrap(
              spacing: 8,
              children: [
                GlassPillButton(
                  label: 'All',
                  selected: true,
                  compact: true,
                  onTap: () => taps++,
                ),
                GlassPillButton(
                  label: 'Salary',
                  icon: LucideIcons.briefcase,
                  compact: true,
                  onTap: () => taps++,
                ),
                GlassPillButton(
                  label: 'Use 15,400',
                  icon: LucideIcons.arrowLeftRight,
                  tintColor: const Color(0xFF2563EB),
                  compact: true,
                  onTap: () => taps++,
                ),
              ],
            ),
          ),
        );

        final nativePills = tester
            .widgetList<NativeLiquidGlassButton>(
              find.byType(NativeLiquidGlassButton),
            )
            .toList();
        expect(nativePills.length, 3);
        expect(nativePills[0].variantName, 'prominent');
        expect(nativePills[1].variantName, 'glass');
        expect(nativePills[1].sfSymbol, 'briefcase');
        expect(nativePills[2].variantName, 'tinted');
        expect(nativePills[2].sfSymbol, 'arrow.left.arrow.right');

        nativePills[0].onPressed?.call();
        nativePills[2].onPressed?.call();
        expect(taps, 2);

        // Android / non-native iOS keeps pure-Flutter pill rendering.
        PlatformLiquidGlass.isIosNativeOverride = false;
        await tester.pumpWidget(
          _wrapTestApp(
            child: GlassPillButton(
              label: '25%',
              compact: true,
              onTap: () => taps++,
            ),
          ),
        );
        expect(find.byType(NativeLiquidGlassButton), findsNothing);
        await tester.tap(find.text('25%'));
        expect(taps, 3);
      },
    );

    testWidgets(
      'Two-phase unfreeze remounts native views underneath opaque RawImage before lifting snapshot',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;

        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, 2, 2),
          Paint()..color = const Color(0xFF0F172A),
        );
        final picture = recorder.endRecording();
        final dummyImg = await picture.toImage(2, 2);
        picture.dispose();

        await tester.pumpWidget(
          _wrapTestApp(
            child: AnimatedBuilder(
              animation: Listenable.merge([
                NativeBackdropFreeze.snapshot,
                NativeBackdropFreeze.unmountNativeViews,
              ]),
              builder: (context, _) {
                final frozen = NativeBackdropFreeze.snapshot.value;
                final hideNative =
                    NativeBackdropFreeze.unmountNativeViews.value;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    NativeGlassScope(
                      allowNativeViews: !hideNative,
                      child: Center(
                        child: AppGlassButton(
                          label: 'Sign In',
                          onPressed: () {},
                        ),
                      ),
                    ),
                    if (frozen != null)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: RawImage(image: frozen, fit: BoxFit.fill),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );

        // Freeze active: RawImage shown, native UiKitView unmounted.
        NativeBackdropFreeze.snapshot.value = dummyImg;
        NativeBackdropFreeze.unmountNativeViews.value = true;
        await tester.pump();
        expect(find.byType(RawImage), findsOneWidget);
        expect(find.byType(NativeLiquidGlassButton), findsNothing);

        // Phase 1 unfreeze: native UiKitView remounts UNDERNEATH RawImage.
        NativeBackdropFreeze.unmountNativeViews.value = false;
        await tester.pump();
        expect(find.byType(RawImage), findsOneWidget);
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);

        // Phase 2 unfreeze: RawImage lifts cleanly, native button stays warm.
        NativeBackdropFreeze.resetForTest();
        await tester.pump();
        expect(find.byType(RawImage), findsNothing);
        expect(find.byType(NativeLiquidGlassButton), findsOneWidget);
      },
    );

    testWidgets(
      'AuthScaffold renders 120fps pure-Flutter iOS glass buttons per page (no stacked shell overlay, zero UiKitView glitches on Cupertino push/pop)',
      (tester) async {
        PlatformLiquidGlass.isIosNativeOverride = true;
        final connectivity = ConnectivityMonitor(
          overrideStream: const Stream<bool>.empty(),
          initialOnline: true,
          debounceDuration: Duration.zero,
        );
        await connectivity.initialize();
        final settingsCtrl = AppSettingsController(
          repository: _InMemorySettingsRepository(),
          connectivityMonitor: connectivity,
        );
        Get.put<AppSettingsController>(settingsCtrl);
        addTearDown(() {
          Get.reset();
          connectivity.dispose();
        });

        final router = GoRouter(
          initialLocation: '/login',
          routes: [
            GoRoute(
              path: '/login',
              pageBuilder: (context, state) => NoTransitionPage<void>(
                key: state.pageKey,
                child: AuthScaffold(
                  title: 'Welcome Back',
                  subtitle: 'Sign in',
                  enableNativeTopBar: true,
                  formChild: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppGlassButton(
                        label: 'Forgot password?',
                        variant: AppGlassButtonVariant.plain,
                        expand: false,
                        onPressed: () => context.push('/forgot-password'),
                      ),
                      AppGlassButton(
                        label: 'Sign In',
                        variant: AppGlassButtonVariant.prominent,
                        onPressed: () {},
                      ),
                      GoogleAuthSection(
                        isBusy: false,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/forgot-password',
              builder: (context, state) => AuthScaffold(
                title: 'Reset Password',
                subtitle: 'Enter email',
                onBack: () => context.pop(),
                formChild: AppGlassButton(
                  label: 'Send Reset Link',
                  variant: AppGlassButtonVariant.prominent,
                  onPressed: () {},
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.light(),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              flutter_cupertino.DefaultCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        // Sign In landing page mounts native iOS 26/27 Liquid Glass ONLY on the
        // top-right Theme & Language buttons (2), while Sign In & Continue with
        // Google stay in 120fps pure-Flutter pill Liquid Glass.
        expect(find.byType(NativeLiquidGlassButton), findsNWidgets(2));
        expect(find.text('Sign In'), findsOneWidget);
        final googleBtnFinder = find.byKey(const ValueKey('google_liquid_glass_btn'));
        expect(googleBtnFinder, findsOneWidget);
        final googleBox =
            tester.widget<Container>(googleBtnFinder).decoration as BoxDecoration;
        expect(googleBox.borderRadius, BorderRadius.circular(999));

        // Push Forgot Password -> SecondaryRouteNativeGlassGate immediately
        // unmounts Login's top-bar UiKitViews so navigation is 100% glitch-free.
        await tester.tap(find.text('Forgot password?'));
        await tester.pumpAndSettle();

        expect(find.byType(NativeLiquidGlassButton), findsNothing);
        expect(find.text('Reset Password'), findsOneWidget);
        expect(find.text('Send Reset Link'), findsOneWidget);

        // Pop back to Login -> native Theme & Language buttons cleanly remount.
        await tester.tap(find.byTooltip('Back to Sign In'));
        await tester.pumpAndSettle();

        expect(find.byType(NativeLiquidGlassButton), findsNWidgets(2));
        expect(find.text('Welcome Back'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
      },
    );

    testWidgets(
        'ExchangeRateSheet mounts native iOS 26/27 New|Old SYP & Manual|Live API switches and rescales live',
        (tester) async {
      PlatformLiquidGlass.isIosNativeOverride = true;
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final connectivity = ConnectivityMonitor();
      final repo = _InMemorySettingsRepository();
      final fakeLiveRepo = _FakeLiveExchangeRateRepository(
        LiveExchangeRateEntity(
          market: ExchangeRateQuote(
            buyCanonical: 15450,
            sellCanonical: 15500,
            midCanonical: 15475,
            timestampUtc: DateTime.utc(2026, 12, 8, 13, 0),
          ),
          centralBank: ExchangeRateQuote(
            buyCanonical: 13400,
            sellCanonical: 13500,
            midCanonical: 13450,
            timestampUtc: DateTime.utc(2026, 12, 8, 2, 0),
          ),
          timestampUtc: DateTime.utc(2026, 12, 8, 13, 24),
          fetchedAtUtc: DateTime.utc(2026, 12, 8, 13, 25),
        ),
      );

      Get.put<AppSettingsController>(
        AppSettingsController(
          repository: repo,
          connectivityMonitor: connectivity,
          fetchLiveExchangeRate: FetchLiveExchangeRateUseCase(fakeLiveRepo),
        ),
      );
      addTearDown(() {
        Get.reset();
        connectivity.dispose();
        AppFormatters.activeSypDenomination = SypDenomination.oldSyp;
      });

      await tester.pumpWidget(
        _wrapTestApp(
          child: const ExchangeRateSheet(),
        ),
      );
      await tester.pumpAndSettle();

      // Top-right New | Old SYP switch and Manual | Live API switch are mounted
      final sypSwitchFinder =
          find.byKey(const ValueKey('syp_denomination_switch'));
      final modeSwitchFinder =
          find.byKey(const ValueKey('exchange_rate_mode_switch'));
      expect(sypSwitchFinder, findsOneWidget);
      expect(modeSwitchFinder, findsOneWidget);
      expect(find.byType(NativeLiquidGlassSegmentedControl), findsNWidgets(2));

      // Starts in Old SYP (15,000, -500/+500)
      expect(find.textContaining('15,000'), findsWidgets);

      // Flip top-right switch to New SYP -> rescales instantaneously to 150
      final sypControl = tester.widget<GlassSegmentedControl<SypDenomination>>(
        sypSwitchFinder,
      );
      sypControl.onChanged(SypDenomination.newSyp);
      await tester.pumpAndSettle();
      expect(
        Get.find<AppSettingsController>().sypDenomination,
        SypDenomination.newSyp,
      );
      expect(find.textContaining('150'), findsWidgets);

      // Switch to Live API mode -> fetches & displays 154.75 (Buy 154.5 / Mid 154.75 / Sell 155)
      final modeControl =
          tester.widget<GlassSegmentedControl<ExchangeRateMode>>(
        modeSwitchFinder,
      );
      modeControl.onChanged(ExchangeRateMode.liveApi);
      await tester.pumpAndSettle();
      expect(find.textContaining('154.75'), findsWidgets);
      expect(find.text('154.5'), findsOneWidget);
      expect(find.text('155'), findsOneWidget);
    });
  });
}

class _InitCountProbe extends StatefulWidget {
  const _InitCountProbe({required this.onInit, required this.child});

  final VoidCallback onInit;
  final Widget child;

  @override
  State<_InitCountProbe> createState() => _InitCountProbeState();
}

class _InitCountProbeState extends State<_InitCountProbe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _InMemorySettingsRepository implements SettingsRepository {
  AppSettings _settings = const AppSettings();

  @override
  AppSettings loadSettings({String? uid}) => _settings;

  @override
  Future<void> saveLocale(Locale locale) async {
    _settings = _settings.copyWith(locale: locale);
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
  }

  @override
  Future<void> saveBalanceCurrency(CurrencyCode currency, {String? uid}) async {
    _settings = _settings.copyWith(balanceCurrency: currency);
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
  Future<void> saveSypDenomination(SypDenomination unit, {String? uid}) async {
    _settings = _settings.copyWith(sypDenomination: unit);
  }

  @override
  Future<void> saveExchangeRateMode(ExchangeRateMode mode, {String? uid}) async {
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
  Future<void> saveCachedLiveRate(
    LiveExchangeRateEntity rate, {
    String? uid,
  }) async {
    _settings = _settings.copyWith(cachedLiveRate: () => rate);
  }
}

class _FakeLiveExchangeRateRepository implements LiveExchangeRateRepository {
  _FakeLiveExchangeRateRepository(this.entity);
  final LiveExchangeRateEntity entity;

  @override
  Future<LiveExchangeRateEntity> fetchLatestUsdRate({
    String lang = 'en',
    bool forceRefresh = false,
  }) async {
    return entity;
  }
}
