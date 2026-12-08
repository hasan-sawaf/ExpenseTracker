import 'dart:ui' show TextAlign, TextDirection;

/// Resolves dynamic text directionality and alignment from typed content using
/// UAX #9 first-strong directional character detection.
///
/// Neutral characters (whitespace, punctuation, quotes, currency signs, emojis)
/// and weak characters (ASCII / Arabic-Indic digits, diacritics) are skipped so
/// inputs like `"100 ليرة"` detect [TextDirection.rtl] and `"$50 Coffee"`
/// detect [TextDirection.ltr], while mixed sentences like `"فاتورة Uber"` retain
/// the base direction established by their first strong character.
abstract final class BidiTextHelper {
  /// Returns the [TextDirection] of the first strong directional rune in
  /// [text], or `null` when [text] is null/empty or contains only weak/neutral
  /// characters.
  static TextDirection? detectFirstStrongDirection(String? text) {
    if (text == null || text.isEmpty) return null;
    for (final rune in text.runes) {
      if (_isStrongRtlRune(rune)) return TextDirection.rtl;
      if (_isStrongLtrRune(rune)) return TextDirection.ltr;
    }
    return null;
  }

  /// Computes effective [TextDirection] and [TextAlign] for a text field.
  ///
  /// - When [explicitDirection] is supplied (e.g. email, numeric, or `DELETE`
  ///   confirmation inputs), that fixed direction is respected.
  /// - Otherwise, the direction follows the first strong directional character
  ///   in [text], falling back to the [hintText] direction (or [fallbackDirection])
  ///   while the field is empty or contains only weak/neutral characters.
  static ({TextDirection textDirection, TextAlign textAlign}) resolveInputLayout({
    required String text,
    required TextDirection fallbackDirection,
    String? hintText,
    TextDirection? explicitDirection,
    TextAlign? explicitAlign,
  }) {
    if (explicitDirection != null) {
      return (
        textDirection: explicitDirection,
        textAlign: explicitAlign ?? TextAlign.start,
      );
    }

    final detected = detectFirstStrongDirection(text);
    if (detected != null) {
      return (
        textDirection: detected,
        textAlign: explicitAlign ??
            (detected == TextDirection.rtl ? TextAlign.right : TextAlign.left),
      );
    }

    final hintDirection = detectFirstStrongDirection(hintText);
    final emptyDirection = hintDirection ?? fallbackDirection;
    return (
      textDirection: emptyDirection,
      textAlign: explicitAlign ??
          (hintDirection != null
              ? (hintDirection == TextDirection.rtl
                  ? TextAlign.right
                  : TextAlign.left)
              : TextAlign.start),
    );
  }

  static bool _isStrongRtlRune(int rune) {
    // Explicit Right-to-Left Mark (RLM) and Arabic Letter Mark (ALM).
    if (rune == 0x200F || rune == 0x061C) return true;

    // Hebrew strong letters (excludes cantillation & niqqud marks).
    if (rune >= 0x05D0 && rune <= 0x05F4) return true;

    // Arabic letters (excludes 0x064B..0x065F Tashkeel, 0x0660..0x0669 digits,
    // 0x06F0..0x06F9 extended digits, and Arabic punctuation).
    if ((rune >= 0x0620 && rune <= 0x064A) ||
        rune == 0x066E ||
        rune == 0x066F ||
        (rune >= 0x0671 && rune <= 0x06D3) ||
        rune == 0x06D5 ||
        rune == 0x06EE ||
        rune == 0x06EF ||
        (rune >= 0x06FA && rune <= 0x06FC) ||
        rune == 0x06FF) {
      return true;
    }

    // Syriac, Arabic Supplement, Thaana, NKo letters, Samaritan, Mandaic,
    // Arabic Extended-A / Extended-B (excluding combining marks >= 0x08D3).
    if ((rune >= 0x0710 && rune <= 0x072F) ||
        (rune >= 0x074D && rune <= 0x07A5) ||
        rune == 0x07B1 ||
        (rune >= 0x07CA && rune <= 0x07EA) ||
        (rune >= 0x0800 && rune <= 0x08D2)) {
      return true;
    }

    // Arabic Presentation Forms-A and Forms-B.
    if ((rune >= 0xFB50 && rune <= 0xFBC2) ||
        (rune >= 0xFBD3 && rune <= 0xFD3D) ||
        (rune >= 0xFD50 && rune <= 0xFD8F) ||
        (rune >= 0xFD92 && rune <= 0xFDC7) ||
        (rune >= 0xFDF0 && rune <= 0xFDFC) ||
        (rune >= 0xFE70 && rune <= 0xFEFC)) {
      return true;
    }

    // Adlam (supplementary RTL script).
    if (rune >= 0x1E900 && rune <= 0x1E943) return true;

    return false;
  }

  static bool _isStrongLtrRune(int rune) {
    // Explicit Left-to-Right Mark (LRM).
    if (rune == 0x200E) return true;

    // Basic ASCII Latin letters.
    if ((rune >= 0x0041 && rune <= 0x005A) ||
        (rune >= 0x0061 && rune <= 0x007A)) {
      return true;
    }

    // Latin-1 Supplement / Latin Extended letters (exclude multiplication/division signs).
    if ((rune >= 0x00C0 && rune <= 0x02AF) &&
        rune != 0x00D7 &&
        rune != 0x00F7) {
      return true;
    }

    // Greek, Cyrillic, Armenian, Georgian, South Asian / SE Asian scripts.
    if ((rune >= 0x0386 && rune <= 0x058F) ||
        (rune >= 0x0900 && rune <= 0x1FFF)) {
      return true;
    }

    // CJK, Hiragana, Katakana, Hangul, Fullwidth Latin letters.
    if ((rune >= 0x2C00 && rune <= 0x2FEF) ||
        (rune >= 0x3040 && rune <= 0xD7AF) ||
        (rune >= 0xF900 && rune <= 0xFAFF) ||
        (rune >= 0xFF21 && rune <= 0xFF3A) ||
        (rune >= 0xFF41 && rune <= 0xFF5A)) {
      return true;
    }

    return false;
  }
}
