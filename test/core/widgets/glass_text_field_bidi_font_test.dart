import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/platform/ui/android/android_bottom_nav_bar.dart';
import 'package:expense_tracker/core/platform/ui/android/android_glass_button.dart';
import 'package:expense_tracker/core/platform/ui/android/android_glass_segmented_control.dart';
import 'package:expense_tracker/core/platform/ui/android/android_google_auth_button.dart';
import 'package:expense_tracker/core/platform/ui/ios/ios_glass_button.dart';
import 'package:expense_tracker/core/platform/ui/ios/ios_google_auth_button.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/utils/bidi_text_helper.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart'
    show GlassSegment;
import 'package:expense_tracker/core/widgets/glass_text_field.dart';
import 'package:expense_tracker/core/widgets/navigation/app_adaptive_bottom_nav_bar.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
// ignore: deprecated_member_use
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_localizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapBidiTest({
  required Widget child,
  required bool isArabicLocale,
}) {
  final theme = AppTheme.light(isArabic: isArabicLocale);
  final fontFamily = AppTheme.fontFamilyFor(isArabic: isArabicLocale);
  final fallback = AppTheme.fontFamilyFallbackFor(isArabic: isArabicLocale);
  final direction = isArabicLocale ? TextDirection.rtl : TextDirection.ltr;

  return MaterialApp(
    theme: theme,
    themeAnimationDuration: Duration.zero,
    locale: Locale(isArabicLocale ? 'ar' : 'en'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
      GlobalCupertinoLocalizations.delegate,
      // ignore: deprecated_member_use
      flutter_localizations.GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, home) => Directionality(
      textDirection: direction,
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fallback,
        ),
        child: home ?? const SizedBox.shrink(),
      ),
    ),
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  group('BidiTextHelper UAX #9 first-strong detection', () {
    test('detects strong RTL, strong LTR, neutral-prefixed, and mixed strings',
        () {
      expect(BidiTextHelper.detectFirstStrongDirection(null), isNull);
      expect(BidiTextHelper.detectFirstStrongDirection(''), isNull);
      expect(BidiTextHelper.detectFirstStrongDirection('   12345  ... '), isNull);
      expect(BidiTextHelper.detectFirstStrongDirection('١٥٠٠٠'), isNull);

      expect(
        BidiTextHelper.detectFirstStrongDirection('فاتورة كهرباء'),
        TextDirection.rtl,
      );
      expect(
        BidiTextHelper.detectFirstStrongDirection('   100 ليرة'),
        TextDirection.rtl,
      );
      expect(
        BidiTextHelper.detectFirstStrongDirection('🍔 برجر الدجاج'),
        TextDirection.rtl,
      );
      expect(
        BidiTextHelper.detectFirstStrongDirection('اشتراك Netflix الشهري'),
        TextDirection.rtl,
      );

      expect(
        BidiTextHelper.detectFirstStrongDirection('Supermarket'),
        TextDirection.ltr,
      );
      expect(
        BidiTextHelper.detectFirstStrongDirection('  \$50 Coffee'),
        TextDirection.ltr,
      );
      expect(
        BidiTextHelper.detectFirstStrongDirection('☕ Uber رحلة'),
        TextDirection.ltr,
      );
    });

    test('resolveInputLayout honors explicit override and falls back cleanly',
        () {
      final explicit = BidiTextHelper.resolveInputLayout(
        text: 'مرحبا',
        fallbackDirection: TextDirection.rtl,
        explicitDirection: TextDirection.ltr,
        explicitAlign: TextAlign.center,
      );
      expect(explicit.textDirection, TextDirection.ltr);
      expect(explicit.textAlign, TextAlign.center);

      final emptyLtr = BidiTextHelper.resolveInputLayout(
        text: '',
        fallbackDirection: TextDirection.ltr,
        hintText: 'e.g., Coffee',
      );
      expect(emptyLtr.textDirection, TextDirection.ltr);
      expect(emptyLtr.textAlign, TextAlign.left);

      final emptyRtl = BidiTextHelper.resolveInputLayout(
        text: '',
        fallbackDirection: TextDirection.rtl,
        hintText: 'مثال: قهوة',
      );
      expect(emptyRtl.textDirection, TextDirection.rtl);
      expect(emptyRtl.textAlign, TextAlign.right);
    });
  });

  group('Bundled Arabic & Latin fonts + GlassTextField dynamic BiDi', () {
    testWidgets('FontManifest bundles both Cairo and PlusJakartaSans weights',
        (tester) async {
      final manifestJson = await rootBundle.loadString('FontManifest.json');
      final decoded = jsonDecode(manifestJson) as List<dynamic>;
      final families = decoded
          .whereType<Map<String, dynamic>>()
          .map((e) => e['family'])
          .toSet();
      expect(families, contains('Cairo'));
      expect(families, contains('PlusJakartaSans'));
    });

    testWidgets(
        'Theme and GlassTextField apply Cairo font/fallback in EN & AR and adapt direction dynamically',
        (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);

      // 1. Mount inside English (LTR) UI
      await tester.pumpWidget(
        _wrapBidiTest(
          isArabicLocale: false,
          child: GlassTextField(
            controller: ctrl,
            label: 'Title',
            hintText: 'e.g., Supermarket',
            errorText: 'Required field',
            showClearButton: true,
          ),
        ),
      );

      final enContext = tester.element(find.byType(TextField));
      final enTheme = Theme.of(enContext);
      expect(enTheme.textTheme.bodyMedium?.fontFamily, 'PlusJakartaSans');
      expect(enTheme.textTheme.bodyMedium?.fontFamilyFallback, contains('Cairo'));
      expect(
        enTheme.inputDecorationTheme.hintStyle?.fontFamilyFallback,
        contains('Cairo'),
      );
      expect(
        enTheme.inputDecorationTheme.labelStyle?.fontFamilyFallback,
        contains('Cairo'),
      );
      expect(
        enTheme.inputDecorationTheme.errorStyle?.fontFamilyFallback,
        contains('Cairo'),
      );

      var textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.style?.fontFamily, 'PlusJakartaSans');
      expect(textField.style?.fontFamilyFallback, contains('Cairo'));
      expect(textField.decoration?.hintStyle?.fontFamilyFallback, contains('Cairo'));
      expect(textField.textDirection, TextDirection.ltr);

      // 2. Type Arabic inside English UI -> automatically sets RTL & right align
      await tester.enterText(find.byType(TextField), 'فاتورة كهرباء');
      await tester.pump();

      textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.textDirection, TextDirection.rtl);
      expect(textField.textAlign, TextAlign.right);
      expect(textField.style?.fontFamilyFallback, contains('Cairo'));

      // 3. Mixed typing (Arabic -> English mid-sentence) keeps base RTL
      await tester.enterText(find.byType(TextField), 'فاتورة كهرباء Eden');
      await tester.pump();

      textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.textDirection, TextDirection.rtl);
      expect(textField.textAlign, TextAlign.right);
      expect(ctrl.text, 'فاتورة كهرباء Eden');

      // 4. Clear field -> reverts cleanly back to LTR (English context)
      await tester.tap(find.byTooltip('Clear'));
      await tester.pumpAndSettle();

      expect(ctrl.text, isEmpty);
      textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.textDirection, TextDirection.ltr);
      expect(textField.textAlign, TextAlign.left);

      // 5. Switch to Arabic (RTL) UI and type English -> sets LTR & left align
      await tester.pumpWidget(
        _wrapBidiTest(
          isArabicLocale: true,
          child: GlassTextField(
            controller: ctrl,
            label: 'العنوان',
            hintText: 'مثال: سوبر ماركت',
            showClearButton: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.style?.fontFamily, 'Cairo');
      expect(textField.textDirection, TextDirection.rtl);
      expect(textField.textAlign, TextAlign.right);

      await tester.enterText(find.byType(TextField), 'Coffee Shop');
      await tester.pump();

      textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.textDirection, TextDirection.ltr);
      expect(textField.textAlign, TextAlign.left);
      expect(textField.style?.fontFamily, 'Cairo');

      // 6. Clear again -> reverts cleanly back to Arabic (RTL) context/hint
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();

      textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.textDirection, TextDirection.rtl);
      expect(textField.textAlign, TextAlign.right);
    });

    testWidgets('preserves explicit LTR constraint for numeric/email fields',
        (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        _wrapBidiTest(
          isArabicLocale: true,
          child: GlassTextField(
            controller: ctrl,
            hintText: 'you@example.com',
            textDirection: TextDirection.ltr,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'user@example.com');
      await tester.pump();

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.textDirection, TextDirection.ltr);
      expect(textField.style?.fontFamily, 'Cairo');
      expect(
        textField.style?.fontFamilyFallback,
        contains('PlusJakartaSans'),
      );
    });

    testWidgets(
        'buttons, pills, segmented controls, and bottom nav bar resolve bundled font and fallback',
        (tester) async {
      PlatformLiquidGlass.isIosNativeOverride = false;
      addTearDown(() => PlatformLiquidGlass.isIosNativeOverride = null);

      const navItems = [
        AppBottomNavItem(
          label: 'Overview',
          icon: LucideIcons.layoutGrid,
          sfSymbol: 'square.grid.2x2',
        ),
        AppBottomNavItem(
          label: 'History',
          icon: LucideIcons.history,
          sfSymbol: 'clock.arrow.circlepath',
        ),
      ];

      await tester.pumpWidget(
        _wrapBidiTest(
          isArabicLocale: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AndroidGlassButton(label: 'Sign In', onPressed: () {}),
                AndroidGlassPillButton(label: 'Pill', onTap: () {}),
                AndroidGoogleAuthButton(
                  label: 'Google EN',
                  enabled: true,
                  onPressed: () {},
                ),
                IosGlassButton(label: 'iOS Capsule', onPressed: () {}),
                IosGoogleAuthButton(
                  label: 'iOS Google',
                  enabled: true,
                  onPressed: () {},
                ),
                AndroidGlassSegmentedControl<int>(
                  segments: const [
                    GlassSegment(value: 0, label: 'Expense'),
                    GlassSegment(value: 1, label: 'Income'),
                  ],
                  selected: 0,
                  onChanged: (_) {},
                ),
                AndroidBottomNavBar(
                  items: navItems,
                  currentIndex: 0,
                  onSelect: (_) {},
                ),
              ],
            ),
          ),
        ),
      );

      for (final label in const [
        'Sign In',
        'Pill',
        'Google EN',
        'iOS Capsule',
        'iOS Google',
        'Overview',
      ]) {
        final w = tester.widget<Text>(find.text(label));
        expect(w.style?.fontFamily, 'PlusJakartaSans');
        expect(w.style?.fontFamilyFallback, contains('Cairo'));
      }

      final segStyle = tester.widget<AnimatedDefaultTextStyle>(
        find
            .ancestor(
              of: find.text('Expense'),
              matching: find.byType(AnimatedDefaultTextStyle),
            )
            .first,
      );
      expect(segStyle.style.fontFamily, 'PlusJakartaSans');
      expect(segStyle.style.fontFamilyFallback, contains('Cairo'));

      final ctx = tester.element(find.text('Sign In'));
      final theme = Theme.of(ctx);
      expect(
        theme.filledButtonTheme.style?.textStyle
            ?.resolve(const <WidgetState>{})
            ?.fontFamilyFallback,
        contains('Cairo'),
      );
      expect(
        theme.navigationBarTheme.labelTextStyle
            ?.resolve(const <WidgetState>{})
            ?.fontFamilyFallback,
        contains('Cairo'),
      );

      // Verify Arabic locale switches primary fontFamily to Cairo
      await tester.pumpWidget(
        _wrapBidiTest(
          isArabicLocale: true,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AndroidGlassButton(label: 'تسجيل الدخول', onPressed: () {}),
                IosGlassButton(label: 'حفظ', onPressed: () {}),
                AndroidBottomNavBar(
                  items: const [
                    AppBottomNavItem(
                      label: 'نظرة عامة',
                      icon: LucideIcons.layoutGrid,
                      sfSymbol: 'square.grid.2x2',
                    ),
                  ],
                  currentIndex: 0,
                  onSelect: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final label in const ['تسجيل الدخول', 'حفظ', 'نظرة عامة']) {
        final w = tester.widget<Text>(find.text(label));
        expect(w.style?.fontFamily, 'Cairo');
        expect(w.style?.fontFamilyFallback, contains('PlusJakartaSans'));
      }
    });
  });
}
