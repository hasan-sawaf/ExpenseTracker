import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Builds Light and Dark [ThemeData] configured with [GlassThemeTokens]
/// and crisp bundled bilingual typography (`PlusJakartaSans` for English with
/// `Cairo` fallback for Arabic script, and `Cairo` for Arabic).
abstract final class AppTheme {
  static const String latinFontFamily = 'PlusJakartaSans';
  static const String arabicFontFamily = 'Cairo';

  static String fontFamilyFor({required bool isArabic}) =>
      isArabic ? arabicFontFamily : latinFontFamily;

  static List<String> fontFamilyFallbackFor({required bool isArabic}) =>
      isArabic
          ? const <String>[latinFontFamily]
          : const <String>[arabicFontFamily];

  /// Ensures [arabicFontFamily] (and [latinFontFamily]) are always included in
  /// font fallback chains so Arabic glyphs render in Cairo even inside an
  /// English locale or custom base [TextStyle].
  static List<String> mergeFontFamilyFallback({
    String? primaryFontFamily,
    List<String>? existing,
  }) {
    final merged = <String>[
      ...?existing,
      if (primaryFontFamily != arabicFontFamily) arabicFontFamily,
      if (primaryFontFamily != latinFontFamily) latinFontFamily,
    ];
    return merged.toSet().toList(growable: false);
  }

  /// Resolves a [TextStyle] guaranteed to carry the app's active `fontFamily`
  /// and cross-script `fontFamilyFallback` (`PlusJakartaSans` / `Cairo`).
  static TextStyle resolveTextStyle(
    BuildContext context, [
    TextStyle? base,
  ]) {
    final isArabic =
        Localizations.maybeLocaleOf(context)?.languageCode == 'ar' ||
            Directionality.of(context) == TextDirection.rtl;
    final defaultStyle = DefaultTextStyle.of(context).style;
    final themeStyle = Theme.of(context).textTheme.bodyMedium;
    final effectiveFamily = base?.fontFamily ??
        defaultStyle.fontFamily ??
        themeStyle?.fontFamily ??
        fontFamilyFor(isArabic: isArabic);
    return (base ?? const TextStyle()).copyWith(
      fontFamily: effectiveFamily,
      fontFamilyFallback: mergeFontFamilyFallback(
        primaryFontFamily: effectiveFamily,
        existing: base?.fontFamilyFallback ??
            defaultStyle.fontFamilyFallback ??
            themeStyle?.fontFamilyFallback,
      ),
    );
  }

  /// Kept as an instant startup hook now that `PlusJakartaSans` and `Cairo`
  /// weights (`w400`–`w800`) are bundled natively in `pubspec.yaml`.
  static Future<void> preloadFonts() => Future<void>.value();

  static ThemeData light({bool isArabic = false}) => _build(
        brightness: Brightness.light,
        tokens: GlassThemeTokens.light,
        isArabic: isArabic,
      );

  static ThemeData dark({bool isArabic = false}) => _build(
        brightness: Brightness.dark,
        tokens: GlassThemeTokens.dark,
        isArabic: isArabic,
      );

  static ThemeData _build({
    required Brightness brightness,
    required GlassThemeTokens tokens,
    required bool isArabic,
  }) {
    final radius = BorderRadius.circular(GlassThemeTokens.inputRadius);
    final fontFamily = fontFamilyFor(isArabic: isArabic);
    final fontFamilyFallback = fontFamilyFallbackFor(isArabic: isArabic);
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      scaffoldBackgroundColor: tokens.canvasBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: tokens.primary,
        brightness: brightness,
        primary: tokens.primary,
        error: tokens.danger,
        surface: tokens.canvasBg,
      ),
    );

    final textTheme = base.textTheme.apply(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      bodyColor: tokens.textPrimary,
      displayColor: tokens.textPrimary,
    );
    final primaryTextTheme = base.primaryTextTheme.apply(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: primaryTextTheme,
      extensions: [tokens],
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: tokens.primary,
        selectionColor: tokens.primarySoft,
        selectionHandleColor: tokens.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.inputFill,
        hintStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: tokens.hintColor,
          fontSize: 14.5,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: tokens.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: tokens.primary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        helperStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: tokens.textMuted,
          fontSize: 12,
        ),
        prefixStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: tokens.textMuted,
        ),
        suffixStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: tokens.textMuted,
        ),
        counterStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: tokens.textMuted,
          fontSize: 11.5,
        ),
        prefixIconColor: tokens.hintColor,
        suffixIconColor: tokens.hintColor,
        errorStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: tokens.danger,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.glassBorderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.glassBorderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.danger, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.danger, width: 1.8),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelTextStyle: WidgetStatePropertyAll<TextStyle>(
          TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
