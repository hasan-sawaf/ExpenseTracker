import 'package:flutter/services.dart';

/// Live [TextInputFormatter] that formats monetary amounts and exchange rates
/// with ASCII comma thousands separators as the user types (e.g. `15000` -> `15,000`,
/// `150000` -> `150,000`, `1000000` -> `1,000,000`, `12500.5` -> `12,500.5`).
///
/// Features:
/// - Normalizes Arabic-Indic (`٠-٩`) and Eastern Arabic-Indic (`۰-۹`) digits.
/// - Preserves accurate cursor position on typing, middle-editing, and paste.
/// - Handles backspace directly after a comma by deleting the preceding digit.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter({
    this.allowDecimal = false,
    this.maxIntegerDigits = 12,
    this.maxDecimalDigits = 2,
  });

  final bool allowDecimal;
  final int maxIntegerDigits;
  final int maxDecimalDigits;

  /// Normalizes Arabic/Persian numerals and decimal separator to standard ASCII.
  static String normalizeDigits(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        // Arabic-Indic digits ٠-٩
        buf.writeCharCode(0x30 + (rune - 0x0660));
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        // Eastern Arabic-Indic digits ۰-۹
        buf.writeCharCode(0x30 + (rune - 0x06F0));
      } else if (rune == 0x066B) {
        // Arabic decimal separator ٫
        buf.write('.');
      } else {
        buf.writeCharCode(rune);
      }
    }
    return buf.toString();
  }

  /// Inserts ASCII comma thousands separators into a string of integer digits.
  static String insertCommas(String digits) {
    if (digits.length <= 3) return digits;
    final buf = StringBuffer();
    final remainder = digits.length % 3;
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (i - remainder) % 3 == 0) {
        buf.write(',');
      }
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var rawText = normalizeDigits(newValue.text);
    var cursorOffset = newValue.selection.end;

    // If the user pressed backspace directly after a comma, delete the digit before it
    // instead of letting re-formatting silently put the comma back.
    if (oldValue.selection.isCollapsed &&
        newValue.selection.isCollapsed &&
        oldValue.text.length == newValue.text.length + 1 &&
        cursorOffset >= 0 &&
        cursorOffset < oldValue.text.length &&
        oldValue.text[cursorOffset] == ',' &&
        cursorOffset > 0) {
      rawText =
          rawText.substring(0, cursorOffset - 1) + rawText.substring(cursorOffset);
      cursorOffset -= 1;
    }

    if (rawText.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final clampedCursor = cursorOffset.clamp(0, rawText.length);

    // Count significant tokens (digits + first decimal point) before cursor.
    var significantBeforeCursor = 0;
    var seenDotForCursor = false;
    for (var i = 0; i < clampedCursor; i++) {
      final ch = rawText[i];
      if (_isAsciiDigit(ch)) {
        significantBeforeCursor++;
      } else if (allowDecimal && ch == '.' && !seenDotForCursor) {
        seenDotForCursor = true;
        significantBeforeCursor++;
      }
    }

    // Extract clean integer & decimal parts.
    final intBuf = StringBuffer();
    final decBuf = StringBuffer();
    var hasDot = false;

    for (var i = 0; i < rawText.length; i++) {
      final ch = rawText[i];
      if (_isAsciiDigit(ch)) {
        if (!hasDot) {
          if (intBuf.length < maxIntegerDigits) {
            intBuf.write(ch);
          }
        } else {
          if (decBuf.length < maxDecimalDigits) {
            decBuf.write(ch);
          }
        }
      } else if (allowDecimal && ch == '.' && !hasDot) {
        hasDot = true;
      }
    }

    var intPart = intBuf.toString();
    final decPart = decBuf.toString();

    if (intPart.isEmpty && !hasDot) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Prefix leading '0' when user starts with '.' (e.g. ".5" -> "0.5").
    var addedLeadingZero = false;
    if (intPart.isEmpty && hasDot) {
      intPart = '0';
      addedLeadingZero = true;
    }

    // Strip redundant leading zeros (e.g. "005" -> "5", "00" -> "0").
    var strippedLeadingZeros = 0;
    while (intPart.length > 1 && intPart.startsWith('0')) {
      intPart = intPart.substring(1);
      strippedLeadingZeros++;
    }

    final formattedInt = insertCommas(intPart);
    final formatted = hasDot ? '$formattedInt.$decPart' : formattedInt;

    // Map significant-character cursor count into the formatted string.
    var targetSignificant = significantBeforeCursor - strippedLeadingZeros;
    if (addedLeadingZero) targetSignificant += 1;
    if (targetSignificant < 0) targetSignificant = 0;

    var newCursor = 0;
    var counted = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (counted >= targetSignificant) break;
      final ch = formatted[i];
      if (_isAsciiDigit(ch) || ch == '.') {
        counted++;
      }
      newCursor = i + 1;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: newCursor.clamp(0, formatted.length),
      ),
    );
  }

  static bool _isAsciiDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 0x30 && code <= 0x39;
  }
}
