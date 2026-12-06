import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Builds Light and Dark [ThemeData] configured with [GlassThemeTokens]
/// and crisp bilingual typography (`Plus Jakarta Sans` for English, `Cairo` for Arabic).
abstract final class AppTheme {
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
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: tokens.canvasBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: tokens.primary,
        brightness: brightness,
        primary: tokens.primary,
        error: tokens.danger,
        surface: tokens.canvasBg,
      ),
    );

    final textTheme = isArabic
        ? GoogleFonts.cairoTextTheme(base.textTheme)
        : GoogleFonts.plusJakartaSansTextTheme(base.textTheme);

    final fontFamily = isArabic
        ? GoogleFonts.cairo().fontFamily
        : GoogleFonts.plusJakartaSans().fontFamily;

    return base.copyWith(
      textTheme: textTheme.apply(
        bodyColor: tokens.textPrimary,
        displayColor: tokens.textPrimary,
      ),
      primaryTextTheme: textTheme,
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
          color: tokens.hintColor,
          fontSize: 14.5,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          color: tokens.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          fontFamily: fontFamily,
          color: tokens.primary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: tokens.hintColor,
        suffixIconColor: tokens.hintColor,
        errorStyle: TextStyle(
          fontFamily: fontFamily,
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
    );
  }
}
