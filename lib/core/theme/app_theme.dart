import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Builds Light and Dark [ThemeData] configured with [GlassThemeTokens]
/// and crisp bilingual typography (`Plus Jakarta Sans` for English, `Cairo` for Arabic).
abstract final class AppTheme {
  static String? fontFamilyFor({required bool isArabic}) => isArabic
      ? GoogleFonts.cairo().fontFamily
      : GoogleFonts.plusJakartaSans().fontFamily;

  /// Pre-warms primary Latin (`Plus Jakarta Sans`) and Arabic (`Cairo`) font
  /// weights during app startup so the very first Login/Auth screen paints in
  /// the application font immediately (capped at 1.2s so offline startup never stalls).
  static Future<void> preloadFonts() async {
    try {
      GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w400);
      GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w500);
      GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600);
      GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700);
      GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800);
      GoogleFonts.cairo(fontWeight: FontWeight.w400);
      GoogleFonts.cairo(fontWeight: FontWeight.w500);
      GoogleFonts.cairo(fontWeight: FontWeight.w600);
      GoogleFonts.cairo(fontWeight: FontWeight.w700);
      GoogleFonts.cairo(fontWeight: FontWeight.w800);
      await GoogleFonts.pendingFonts().timeout(
        const Duration(milliseconds: 1200),
        onTimeout: () => const <void>[],
      );
    } catch (_) {
      // Offline or cached fallback — never block startup.
    }
  }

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
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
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

    return base.copyWith(
      textTheme: textTheme.apply(
        fontFamily: fontFamily,
        bodyColor: tokens.textPrimary,
        displayColor: tokens.textPrimary,
      ),
      primaryTextTheme: textTheme.apply(fontFamily: fontFamily),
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
