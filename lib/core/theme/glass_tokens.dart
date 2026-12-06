import 'package:material_ui/material_ui.dart';

/// Liquid Glass theme tokens mirrored 1:1 from the original frontend CSS variables.
@immutable
class GlassThemeTokens extends ThemeExtension<GlassThemeTokens> {
  const GlassThemeTokens({
    required this.canvasBg,
    required this.glassGradientStart,
    required this.glassGradientEnd,
    required this.glassSoft,
    required this.glassBorder,
    required this.glassBorderSubtle,
    required this.glassHighlight,
    required this.textPrimary,
    required this.textMuted,
    required this.hintColor,
    required this.inputFill,
    required this.inputFocusFill,
    required this.primary,
    required this.primaryHover,
    required this.primarySoft,
    required this.income,
    required this.incomeBg,
    required this.incomeBorder,
    required this.expense,
    required this.expenseBg,
    required this.expenseBorder,
    required this.danger,
    required this.dangerBg,
    required this.success,
    required this.successBg,
    required this.shadowColor,
    required this.blob1,
    required this.blob2,
    required this.blob3,
    required this.blob4,
  });

  final Color canvasBg;
  final Color glassGradientStart;
  final Color glassGradientEnd;
  final Color glassSoft;
  final Color glassBorder;
  final Color glassBorderSubtle;
  final Color glassHighlight;
  final Color textPrimary;
  final Color textMuted;
  final Color hintColor;
  final Color inputFill;
  final Color inputFocusFill;
  final Color primary;
  final Color primaryHover;
  final Color primarySoft;
  final Color income;
  final Color incomeBg;
  final Color incomeBorder;
  final Color expense;
  final Color expenseBg;
  final Color expenseBorder;
  final Color danger;
  final Color dangerBg;
  final Color success;
  final Color successBg;
  final Color shadowColor;
  final Color blob1;
  final Color blob2;
  final Color blob3;
  final Color blob4;

  static const double cardRadius = 20;
  static const double modalRadius = 24;
  static const double innerCardRadius = 16;
  static const double inputRadius = 14;
  static const double pillRadius = 999;

  static const GlassThemeTokens light = GlassThemeTokens(
    canvasBg: Color(0xFFEEF3F9),
    glassGradientStart: Color(0xE0FFFFFF), // crisp frosted glass without heavy blur
    glassGradientEnd: Color(0xB8FFFFFF),
    glassSoft: Color(0xB3FFFFFF),
    glassBorder: Color(0xD9FFFFFF), // rgba(255,255,255,0.85)
    glassBorderSubtle: Color(0x4794A3B8), // rgba(148,163,184,0.28)
    glassHighlight: Color(0xF2FFFFFF), // rgba(255,255,255,0.95)
    textPrimary: Color(0xFF0F172A),
    textMuted: Color(0xFF475569),
    hintColor: Color(0xFF94A3B8),
    inputFill: Color(0xD9FFFFFF),
    inputFocusFill: Color(0xF5FFFFFF),
    primary: Color(0xFF2563EB),
    primaryHover: Color(0xFF1D4ED8),
    primarySoft: Color(0x242563EB),
    income: Color(0xFF059669),
    incomeBg: Color(0xB8ECFDF5),
    incomeBorder: Color(0xD9A7F3D0),
    expense: Color(0xFFE11D48),
    expenseBg: Color(0xB8FFF1F2),
    expenseBorder: Color(0xD9FECDD3),
    danger: Color(0xFFDC2626),
    dangerBg: Color(0xCCFEF2F2),
    success: Color(0xFF16A34A),
    successBg: Color(0xD1F0FDF4),
    shadowColor: Color(0x0F0F172A),
    blob1: Color(0x4738BDF8),
    blob2: Color(0x3834D399),
    blob3: Color(0x33A78BFA),
    blob4: Color(0x2E60A5FA),
  );

  static const GlassThemeTokens dark = GlassThemeTokens(
    canvasBg: Color(0xFF080D1A),
    glassGradientStart: Color(0xD91E293B),
    glassGradientEnd: Color(0xBD0F172A),
    glassSoft: Color(0xB31E293B),
    glassBorder: Color(0x26FFFFFF), // rgba(255,255,255,0.15)
    glassBorderSubtle: Color(0x3394A3B8), // rgba(148,163,184,0.20)
    glassHighlight: Color(0x29FFFFFF), // rgba(255,255,255,0.16)
    textPrimary: Color(0xFFF1F5F9),
    textMuted: Color(0xFF94A3B8),
    hintColor: Color(0xFF64748B),
    inputFill: Color(0xC70F172A),
    inputFocusFill: Color(0xE61E293B),
    primary: Color(0xFF60A5FA),
    primaryHover: Color(0xFF3B82F6),
    primarySoft: Color(0x333B82F6),
    income: Color(0xFF34D399),
    incomeBg: Color(0x73064E3B),
    incomeBorder: Color(0x4D34D399),
    expense: Color(0xFFFB7185),
    expenseBg: Color(0x6B881337),
    expenseBorder: Color(0x4DFB7185),
    danger: Color(0xFFF87171),
    dangerBg: Color(0x7A7F1D1D),
    success: Color(0xFF4ADE80),
    successBg: Color(0x8014532D),
    shadowColor: Color(0x73020617),
    blob1: Color(0x422563EB),
    blob2: Color(0x2E10B981),
    blob3: Color(0x338B5CF6),
    blob4: Color(0x290EA5E9),
  );

  @override
  GlassThemeTokens copyWith({
    Color? canvasBg,
    Color? glassGradientStart,
    Color? glassGradientEnd,
    Color? glassSoft,
    Color? glassBorder,
    Color? glassBorderSubtle,
    Color? glassHighlight,
    Color? textPrimary,
    Color? textMuted,
    Color? hintColor,
    Color? inputFill,
    Color? inputFocusFill,
    Color? primary,
    Color? primaryHover,
    Color? primarySoft,
    Color? income,
    Color? incomeBg,
    Color? incomeBorder,
    Color? expense,
    Color? expenseBg,
    Color? expenseBorder,
    Color? danger,
    Color? dangerBg,
    Color? success,
    Color? successBg,
    Color? shadowColor,
    Color? blob1,
    Color? blob2,
    Color? blob3,
    Color? blob4,
  }) {
    return GlassThemeTokens(
      canvasBg: canvasBg ?? this.canvasBg,
      glassGradientStart: glassGradientStart ?? this.glassGradientStart,
      glassGradientEnd: glassGradientEnd ?? this.glassGradientEnd,
      glassSoft: glassSoft ?? this.glassSoft,
      glassBorder: glassBorder ?? this.glassBorder,
      glassBorderSubtle: glassBorderSubtle ?? this.glassBorderSubtle,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      hintColor: hintColor ?? this.hintColor,
      inputFill: inputFill ?? this.inputFill,
      inputFocusFill: inputFocusFill ?? this.inputFocusFill,
      primary: primary ?? this.primary,
      primaryHover: primaryHover ?? this.primaryHover,
      primarySoft: primarySoft ?? this.primarySoft,
      income: income ?? this.income,
      incomeBg: incomeBg ?? this.incomeBg,
      incomeBorder: incomeBorder ?? this.incomeBorder,
      expense: expense ?? this.expense,
      expenseBg: expenseBg ?? this.expenseBg,
      expenseBorder: expenseBorder ?? this.expenseBorder,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
      success: success ?? this.success,
      successBg: successBg ?? this.successBg,
      shadowColor: shadowColor ?? this.shadowColor,
      blob1: blob1 ?? this.blob1,
      blob2: blob2 ?? this.blob2,
      blob3: blob3 ?? this.blob3,
      blob4: blob4 ?? this.blob4,
    );
  }

  @override
  GlassThemeTokens lerp(ThemeExtension<GlassThemeTokens>? other, double t) {
    if (other is! GlassThemeTokens) return this;
    return GlassThemeTokens(
      canvasBg: Color.lerp(canvasBg, other.canvasBg, t)!,
      glassGradientStart: Color.lerp(glassGradientStart, other.glassGradientStart, t)!,
      glassGradientEnd: Color.lerp(glassGradientEnd, other.glassGradientEnd, t)!,
      glassSoft: Color.lerp(glassSoft, other.glassSoft, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassBorderSubtle: Color.lerp(glassBorderSubtle, other.glassBorderSubtle, t)!,
      glassHighlight: Color.lerp(glassHighlight, other.glassHighlight, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      hintColor: Color.lerp(hintColor, other.hintColor, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      inputFocusFill: Color.lerp(inputFocusFill, other.inputFocusFill, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryHover: Color.lerp(primaryHover, other.primaryHover, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeBg: Color.lerp(incomeBg, other.incomeBg, t)!,
      incomeBorder: Color.lerp(incomeBorder, other.incomeBorder, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseBg: Color.lerp(expenseBg, other.expenseBg, t)!,
      expenseBorder: Color.lerp(expenseBorder, other.expenseBorder, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      success: Color.lerp(success, other.success, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
      blob1: Color.lerp(blob1, other.blob1, t)!,
      blob2: Color.lerp(blob2, other.blob2, t)!,
      blob3: Color.lerp(blob3, other.blob3, t)!,
      blob4: Color.lerp(blob4, other.blob4, t)!,
    );
  }
}

extension GlassThemeContextX on BuildContext {
  GlassThemeTokens get glass =>
      Theme.of(this).extension<GlassThemeTokens>() ?? GlassThemeTokens.light;
}
