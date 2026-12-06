import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Builds Light and Dark [ThemeData] configured with [GlassThemeTokens].
abstract final class AppTheme {
  static ThemeData light() => _build(
        brightness: Brightness.light,
        tokens: GlassThemeTokens.light,
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        tokens: GlassThemeTokens.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required GlassThemeTokens tokens,
  }) {
    final isDark = brightness == Brightness.dark;

    return ThemeData(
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
      extensions: [tokens],
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? const Color(0xAD0F172A)
            : const Color(0xB8FFFFFF),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GlassThemeTokens.inputRadius),
          borderSide: BorderSide(color: tokens.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GlassThemeTokens.inputRadius),
          borderSide: BorderSide(color: tokens.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GlassThemeTokens.inputRadius),
          borderSide: BorderSide(color: tokens.primary, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GlassThemeTokens.pillRadius),
        ),
      ),
    );
  }
}
